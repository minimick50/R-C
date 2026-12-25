"""Builds the boss bodies (assets/models/boss_*.glb). Every part is modelled in the space of the pivot that the boss script
moves, and hung there by Models.skin(), so all hit areas, weak points and motion stay in the scripts.
Run: python bosses.py <out_dir> [preview_dir] [name ...]"""
import sys, os, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from common import *  # noqa: E402,F403
from mathutils import noise  # noqa: E402
import mech  # noqa: E402
import numpy as np  # noqa: E402
from forge import X, Y, Z, groove, lathe, piece, span, studs, sym  # noqa: E402
from sculpt import V, ball, blade, box, cap, chain, disc, ell, hoop, smax, smin  # noqa: E402
from sculpt import noise as noise3  # noqa: E402

OUT, PREV, ONLY = sys.argv[1], (sys.argv[2] if len(sys.argv) > 2 else ""), sys.argv[3:]
reset()
paint(paint_krell=((0.95, 0.71, 0.15), 0.42, 0.2), plates_hull=((0.3, 0.31, 0.35), 0.45, 0.5), hull_dark=((0.22, 0.23, 0.27), 0.45, 0.4), metal_frame=((0.42, 0.44, 0.48), 0.38, 0.85), dark_trim=((0.09, 0.09, 0.11), 0.6, 0.2), steel_drill=((0.72, 0.73, 0.77), 0.28, 0.95),
      rubber_hose=((0.07, 0.07, 0.08), 0.8, 0), paint_red=((0.72, 0.17, 0.14), 0.45, 0.2), glow_vent=((1.0, 0.5, 0.18), 0.2, 0, 2.6), glow_lamp=((1.0, 0.9, 0.65), 0.2, 0, 3.5), glow_red=((1.0, 0.28, 0.2), 0.2, 0, 3.5), glow_blue=((0.45, 0.85, 1.0), 0.2, 0, 3.0), glow_teal=((0.4, 1.0, 0.82), 0.2, 0, 3.0),
      brass_trim=((0.84, 0.61, 0.3), 0.3, 0.9), enamel_white=((0.94, 0.94, 0.95), 0.22, 0.1), leather_seat=((0.45, 0.16, 0.13), 0.5, 0), ice_crystal=((0.72, 0.88, 1.0), 0.1, 0.1), basalt_hide=((0.19, 0.14, 0.14), 0.85, 0), chitin_plate=((0.33, 0.22, 0.19), 0.6, 0.1), glow_magma=((1.0, 0.45, 0.1), 0.2, 0, 3.2),
      bone_tooth=((0.95, 0.9, 0.8), 0.45, 0), glyph_stone=((0.46, 0.39, 0.35), 0.8, 0), rock_stone=((0.36, 0.31, 0.3), 0.9, 0), paint_syndicate=((0.66, 0.16, 0.15), 0.42, 0.2), deck_top=((0.26, 0.26, 0.3), 0.6, 0.5))


def dense(keys, step):
    zs, z = [], keys[0][0]
    while z < keys[-1][0]:
        zs.append(z)
        z += step
    return [(q, catmull(keys, q)) for q in zs + [keys[-1][0]]]


def hl(fn, keys, p=4.5, step=0.4, n=40, cx=0.0):
    """A hull lofted along Z. keys: (z, (centre y, half width, half height)); fn(x, y, z) names the material."""
    v, f = loft([ring(G(cx, a, z), G(1, 0, 0), G(0, 1, 0), w, h, n, p) for z, (a, w, h) in dense(keys, step)], n)
    if isinstance(fn, str):
        return v, f, fn
    ms = []
    for q in f:
        c = sum((v[i] for i in q), Vector()) / len(q)
        ms.append(fn(c.x, c.z, -c.y))
    return v, f, ms


def belt(mat, keys, y, h, grow=1.012, p=5.0, step=0.4):
    """A strap running round a hull made by hl() at height y."""
    return hl(mat, [(z * 1.004, (a + y, w * grow, h)) for z, (a, w, _) in keys], p, step, 40)


def rk(c, s, r=(0, 0, 0), sd=0.0, b=0.25, k=0.03, mat="rock_stone"):
    v, f, m = bx(mat, c, s, b, r, 9)
    o, big = G(*c), max(s)
    return [p + (p - o).normalized() * noise.noise(p * (4.0 / big) + Vector((sd, 0, 1))) * big * k for p in v], f, m


def bolts(pts, r=0.07, ax=(1, 1, 0.5)):
    return [el("metal_frame", p, (r * ax[0], r * ax[1], r * ax[2]), 8, 6) for p in pts]


class Boss(Thing):
    def add(self, name, pieces):
        self.part(name, (0, 0, 0), pieces)

    def pair(self, name, pieces):
        self.add(name + "_r", pieces)
        self.add(name + "_l", mirror_x(pieces))

    def done(self, distance=0.8, place=None, view=((0, 3, 0), 14.0, -32)):
        bpy.context.view_layer.update()
        obs = list(self.obs.values())
        for o in obs:
            for q in obs:
                q.hide_render = q is not o
            finish([o], samples=16, distance=distance)
        for o in obs:
            o.hide_render = False
        export(f"{OUT}/{self.name}.glb", obs)
        print(self.name, "DONE", sum(len(o.data.polygons) for o in obs))
        if PREV:
            os.makedirs(PREV, exist_ok=True)
            seen = place or {o.name: (0, 0, 0) for o in obs}
            for o in obs:
                o.hide_render = o.name not in seen
                if o.name in seen:
                    o.location = G(*seen[o.name])
            preview(os.path.join(PREV, self.name + ".png"), target=G(*view[0]), dist=view[1], yaw=view[2], height=0.22, res=(420, 420))
        for o in obs:
            bpy.data.objects.remove(o)
        self.obs = {}


want = lambda n: not ONLY or n in ONLY  # noqa: E731

if want("excavator"):
    t = Boss("boss_excavator")
    b = [hl("paint_krell", [(-2.3, (0, 1.5, 0.75)), (-1.9, (0, 1.85, 0.95)), (0, (0.05, 1.9, 1.0)), (1.7, (0, 1.75, 0.92)), (2.25, (-0.1, 1.35, 0.7))], 5.0, 0.2), belt("dark_trim", [(-2.3, (0, 1.5, 0.75)), (-1.9, (0, 1.85, 0.95)), (0, (0.05, 1.9, 1.0)), (1.7, (0, 1.75, 0.92)), (2.25, (-0.1, 1.35, 0.7))], -0.62, 0.2), belt("metal_frame", [(-2.3, (0, 1.5, 0.75)), (-1.9, (0, 1.85, 0.95)), (0, (0.05, 1.9, 1.0)), (1.7, (0, 1.75, 0.92)), (2.25, (-0.1, 1.35, 0.7))], 0.1, 0.07),
         bx("metal_frame", (0, 1.15, 1.0), (2.3, 1.05, 1.7), 0.4, n=8), bx("paint_krell", (0, 1.72, 0.9), (2.0, 0.2, 1.5), 0.45, n=6), bx("dark_trim", (0, 1.28, 1.78), (2.0, 0.55, 0.3), 0.4), bx("dark_trim", (0, -0.2, 2.2), (1.7, 1.3, 0.3), 0.35)]
    for i in range(6):
        b.append(bx("dark_trim", (-1.25 + i * 0.5, 0.62, -2.12), (0.2, 0.5, 0.2), 0.3, (0, 0, -30), 3))
    for s in (1, -1):
        b += [bx("metal_frame", (1.3 * s, 1.25, -1.2), (1.05, 0.95, 1.7), 0.35, (-8, 0, 0), 7), cy("dark_trim", (0.9 * s, 0.8, -2.0), (0.95 * s, 2.3, -2.25), 0.24, 0.2), rg("metal_frame", (0.95 * s, 2.28, -2.25), (0, 1, -0.15), 0.2, 0.05, 24, 6), tb("rubber_hose", [(1.0 * s, 0.6, 1.6), (1.3 * s, 0.9, 2.1), (0.8 * s, 0.1, 2.5)], [0.1, 0.1, 0.1], 10),
              el("glow_lamp", (1.45 * s, 0.35, 2.02), (0.24, 0.24, 0.12), 18, 10), rg("metal_frame", (1.45 * s, 0.35, 2.02), (0.2 * s, 0, 1), 0.26, 0.05, 24, 6), bx("glow_vent", (1.9 * s, -0.25, -0.6), (0.08, 0.35, 1.4), 0.4, n=4)]
        for j in range(3):
            b += [cy("dark_trim", (1.3 * s - 0.28 + j * 0.28, 1.6, -0.95), (1.3 * s - 0.28 + j * 0.28, 1.95, -1.0), 0.15, 0.15), el("glow_vent", (1.3 * s - 0.28 + j * 0.28, 1.94, -1.0), (0.11, 0.05, 0.11), 12, 6)]
        b += bolts([(1.84 * s, 0.55, z) for z in (-1.4, -0.5, 0.4, 1.2)], 0.08, (0.5, 1, 1))
    # Rams and hoses that hold the cutter up, and a grab rail round the engine deck
    for s in (1, -1):
        b += [cy("dark_trim", (1.25 * s, 0.75, 0.4), (1.02 * s, 0.35, 1.9), 0.17, 0.17), cy("steel_drill", (1.02 * s, 0.35, 1.9), (0.86 * s, 0.1, 2.55), 0.1, 0.1), el("metal_frame", (1.25 * s, 0.75, 0.4), (0.26, 0.26, 0.26), 16, 10),
              tb("rubber_hose", [(0.5 * s, 0.9, 1.8), (0.72 * s, 1.05, 2.4), (0.6 * s, 0.5, 2.75)], [0.07] * 3, 10), tb("metal_frame", [(1.75 * s, 0.95, -2.0), (1.8 * s, 1.35, -1.95), (1.8 * s, 1.35, 0.3), (1.75 * s, 0.95, 0.4)], [0.045] * 4, 8)]
    t.add("body", b)

    def cone(Q, off=0.0):
        z = Q[:, 2]
        r, a = np.hypot(Q[:, 0], Q[:, 1]), np.arctan2(Q[:, 1], Q[:, 0])
        R = np.interp(z, [-0.1, 0.5, 0.75, 1.6, 2.6, 3.4, 3.7], [1.1, 1.24, 1.2, 0.88, 0.5, 0.16, 0.02])
        turn = np.cos(3 * a - 4.6 * np.log(4.4 - np.minimum(z, 3.7) + 0.3) * 3.0)
        fin = np.clip((turn - 0.62) / 0.38, 0, 1) ** 0.6 * np.interp(z, [0.5, 0.8, 3.2, 3.7], [0.0, 0.25, 0.09, 0.0])
        return np.maximum(r - R - fin - off, np.maximum(-0.1 - z, z - 3.72)) * 0.6

    def bits(Q):
        """Carbide teeth sitting on the three fins."""
        out = []
        for k in range(3):
            for z in np.arange(0.95, 3.3, 0.3):
                a = (4.6 * math.log(4.4 - z + 0.3) * 3.0 + k * math.tau) / 3
                R = float(np.interp(z, [0.75, 1.6, 2.6, 3.4], [1.2, 0.88, 0.5, 0.16])) + float(np.interp(z, [0.8, 3.2], [0.25, 0.09]))
                c, n = (math.cos(a) * R, math.sin(a) * R, z), (math.cos(a), math.sin(a), 0.55)
                out.append(cap(Q, c, (c[0] + n[0] * 0.17, c[1] + n[1] * 0.17, c[2] + n[2] * 0.17), 0.085, 0.025))
        return np.min(np.stack(out), axis=0)

    def collar(Q):
        r = np.hypot(Q[:, 0], Q[:, 1])
        d = smax(r - 1.3, np.abs(Q[:, 2] + 0.12) - 0.3, 0.1)
        a = np.arctan2(Q[:, 1], Q[:, 0])
        k = np.round(a / (math.tau / 12)) * (math.tau / 12)
        nut = np.stack([Q[:, 0] * np.cos(k) + Q[:, 1] * np.sin(k), -Q[:, 0] * np.sin(k) + Q[:, 1] * np.cos(k), Q[:, 2]], axis=1)
        return np.minimum(d, disc(nut, (1.12, 0, 0.2), Z, 0.09, 0.08, 0.02))
    span((-1.8, -1.8, -0.8), (1.8, 1.8, 4.0))
    t.add("drill", [piece("steel_drill", cone, 12000, 0.036, 0.12), piece("brass_trim", bits, 3600, 0.02, 0.08), piece("paint_krell", collar, 3200, 0.034, 0.12), cy("dark_trim", (0, 0, -0.75), (0, 0, -0.35), 0.8, 0.95, 32)])

    # The tracks: 1.4 wide, wheels at z = +-1.95 and y = 1.12.  The links are laid along the run by the game (TrackRun)
    TX, TY, TZ, TR = 2.75, 1.12, 1.95, 1.0

    def oval(Q):
        """How far from the line between the two big wheels, seen from the side."""
        return np.hypot(np.maximum(np.abs(Q[:, 2]) - TZ, 0), Q[:, 1] - TY)

    def frame(Q):
        P = sym(Q)
        x = np.abs(P[:, 0] - TX)
        plate = smax(oval(P) - 0.52, x - 0.4, 0.08)
        for z in (-0.95, 0.0, 0.95):
            plate = np.maximum(plate, -np.maximum(np.hypot(P[:, 2] - z, P[:, 1] - TY) - 0.27, 0.3 - x))
        cross = np.minimum(box(P, (0, 1.45, 0), (1.95, 0.5, 1.55), 0.16), np.minimum(cap(P, (0, 1.12, 1.15), (TX, 1.12, 1.15), 0.27), cap(P, (0, 1.12, -1.15), (TX, 1.12, -1.15), 0.27)))
        cross = groove(cross, np.abs(np.abs(P[:, 2]) - 0.8), 0.05, 0.05)
        hang = np.min(np.stack([box(P, (TX, 0.62, z), (0.16, 0.34, 0.1), 0.04) for z in (-1.1, 0, 1.1)]), axis=0)
        return np.min(np.stack([plate, cross, hang]), axis=0)

    def ringed(Q):
        r = np.hypot(Q[:, 0], Q[:, 2])
        return np.minimum(smax(r - 1.55, np.abs(Q[:, 1] - 2.1) - 0.2, 0.06), np.maximum(np.abs(((np.arctan2(Q[:, 0], Q[:, 2]) / math.tau * 40) % 1.0) - 0.5) * 0.24 - 0.06, np.maximum(np.abs(r - 1.6) - 0.09, np.abs(Q[:, 1] - 2.02) - 0.1)))

    def guard(Q, lo, hi, wide):
        P = sym(Q)
        d = np.maximum(np.maximum(oval(P) - hi, lo - oval(P)), np.abs(P[:, 0] - TX) - wide)
        # Over the top and down round both ends, higher in front so that it can climb
        return np.maximum(d, np.where(P[:, 2] > 0, 1.25, 1.0) - P[:, 1])

    def fender(Q):
        lip = guard(Q, 1.3, 1.52, 0.86)
        lip = np.maximum(lip, -guard(Q, 1.0, 1.42, 0.78))
        return lip + 0.012 * noise3(Q, 1.2)

    def stripes(Q):
        P = sym(Q)
        band = np.maximum(np.abs(P[:, 0] - TX - 0.86) - 0.03, np.maximum(np.abs(oval(P) - 1.41) - 0.10, np.where(P[:, 2] > 0, 1.3, 1.05) - P[:, 1]))
        along = np.where(np.abs(P[:, 2]) < TZ, P[:, 2], np.sign(P[:, 2]) * (TZ + 1.41 * np.arctan2(np.abs(P[:, 2]) - TZ, np.maximum(P[:, 1] - TY, 1e-3))))
        return np.maximum(band, np.abs(((along + (oval(P) - 1.41)) / 0.62) % 1.0 - 0.5) * 0.62 - 0.155)

    def step_(Q):
        P = sym(Q)
        rungs = np.min(np.stack([cap(P, (TX + 0.98, y, -0.4), (TX + 0.98, y, 0.2), 0.045) for y in (1.0, 1.4, 1.8)]), axis=0)
        return np.minimum(rungs, np.minimum(cap(P, (TX + 0.98, 0.9, -0.4), (TX + 0.85, 2.4, -0.4), 0.04), cap(P, (TX + 0.98, 0.9, 0.2), (TX + 0.85, 2.4, 0.2), 0.04)))
    span((-4.0, -0.1, -4.0), (4.0, 3.2, 4.0))
    t.add("chassis", [piece("hull_dark", frame, 9000, 0.05, 0.16), piece("metal_frame", ringed, 5000, 0.04, 0.14), piece("paint_krell", fender, 9000, 0.045, 0.15), piece("dark_trim", stripes, 4200, 0.03, 0.1), piece("metal_frame", step_, 1800, 0.026, 0.09)]
          + [el("glow_lamp", (TX * s, 1.95, 3.24), (0.22, 0.18, 0.14), 18, 10) for s in (1, -1)] + [rg("metal_frame", (TX * s, 1.95, 3.2), (0, 0.35, 1), 0.23, 0.06, 24, 6) for s in (1, -1)])

    def sprocket(Q):
        r, a = np.hypot(Q[:, 1], Q[:, 2]), np.arctan2(Q[:, 2], Q[:, 1])
        x = np.abs(Q[:, 0])
        tooth = 0.10 * np.clip(np.cos(a * 13) * 2.2, -1, 1)
        d = smax(r - 0.80 - tooth, np.abs(x - 0.34) - 0.09, 0.03)
        web = np.maximum(r - 0.72, x - 0.26)
        k = np.round(a / (math.tau / 6)) * (math.tau / 6)
        hole = np.hypot(Q[:, 1] * np.cos(k) + Q[:, 2] * np.sin(k) - 0.46, -Q[:, 1] * np.sin(k) + Q[:, 2] * np.cos(k)) - 0.14
        web = np.maximum(web, -hole)
        return np.min(np.stack([d, web, smax(r - 0.24, x - 0.52, 0.05)]), axis=0)
    span((-0.8, -1.1, -1.1), (0.8, 1.1, 1.1))
    t.add("wheel", [piece("metal_frame", sprocket, 6000, 0.024, 0.08), cy("paint_krell", (-0.56, 0, 0), (0.56, 0, 0), 0.13, 0.13, 20)])

    def roller(Q):
        r, x = np.hypot(Q[:, 1], Q[:, 2]), np.abs(Q[:, 0])
        return np.minimum(smax(r - 0.36, np.abs(x - 0.32) - 0.13, 0.05), smax(r - 0.2, x - 0.5, 0.04))
    span((-0.7, -0.5, -0.5), (0.7, 0.5, 0.5))
    t.add("roller", [piece("metal_frame", roller, 1800, 0.022, 0.07)])

    def shoe(Q):
        d = box(Q, (0, 0.0, 0), (0.68, 0.055, 0.215), 0.03)
        ridge = box(Q, (0, -0.10, 0.02), (0.66, 0.075, 0.045), 0.02)
        lugs = np.min(np.stack([box(sym(Q), (x, 0.09, 0), (0.05, 0.075, 0.2), 0.03) for x in (0.18, 0.5)]), axis=0)
        pins = cap(Q, (-0.7, 0.06, 0.215), (0.7, 0.06, 0.215), 0.045)
        return np.min(np.stack([d, ridge, lugs, pins]), axis=0)
    span((-0.9, -0.3, -0.4), (0.9, 0.3, 0.4))
    t.add("link", [piece("dark_trim", shoe, 900, 0.016, 0.05)])
    pl = {"body": (0, 3.2, 0), "drill": (0, 3.0, 2.3), "chassis": (0, 0, 0)}
    t.done(1.0, pl, ((0, 2.4, 0.6), 14.5, -34))

if want("juggernaut"):
    t = Boss("boss_juggernaut")
    b = [hl(lambda x, y, z: "dark_trim" if y > 0.6 and 0.55 < z < 2.2 and abs(x) < 1.1 else "paint_krell", [(-2.6, (0, 1.7, 0.7)), (-2.1, (0, 2.15, 0.92)), (0, (0, 2.3, 0.98)), (1.9, (-0.05, 2.1, 0.9)), (2.6, (-0.2, 1.6, 0.6))], 5.0, 0.25),
         belt("paint_red", [(-2.6, (0, 1.7, 0.7)), (-2.1, (0, 2.15, 0.92)), (0, (0, 2.3, 0.98)), (1.9, (-0.05, 2.1, 0.9)), (2.6, (-0.2, 1.6, 0.6))], -0.2, 0.11), belt("dark_trim", [(-2.6, (0, 1.7, 0.7)), (-2.1, (0, 2.15, 0.92)), (0, (0, 2.3, 0.98)), (1.9, (-0.05, 2.1, 0.9)), (2.6, (-0.2, 1.6, 0.6))], -0.68, 0.13),
         bx("metal_frame", (0, 0.98, 2.35), (2.5, 0.3, 0.4), 0.45), bx("metal_frame", (0, 1.3, 0.45), (2.4, 1.0, 0.45), 0.4), bx("leather_seat", (0, 1.5, 0.95), (1.0, 1.1, 0.3), 0.5, (-8, 0, 0)), bx("dark_trim", (0, 0.25, 2.5), (2.8, 0.36, 0.2), 0.4), bx("metal_frame", (0, 2.05, 0.45), (1.6, 0.25, 0.4), 0.5)]
    for s in (1, -1):
        b += [bx("metal_frame", (1.15 * s, 1.1, 1.5), (0.22, 0.5, 1.9), 0.45), tb("metal_frame", [(1.1 * s, 1.0, 2.4), (0.95 * s, 1.95, 2.05)], [0.08, 0.06], 10), bx("metal_frame", (1.45 * s, 1.4, -1.4), (1.3, 1.1, 1.7), 0.3, (-6, 0, 0), 7), bx("dark_trim", (1.45 * s, 1.45, -0.56), (1.15, 0.85, 0.12), 0.3), cy("dark_trim", (0.5 * s, 0.8, -2.4), (0.5 * s, 1.9, -2.7), 0.22, 0.18), rg("metal_frame", (0.5 * s, 1.9, -2.7), (0, 1, -0.2), 0.18, 0.05, 20, 6), el("glow_lamp", (1.75 * s, -0.35, 2.3), (0.26, 0.2, 0.14), 16, 10), bx("glow_vent", (2.3 * s, 0.2, -0.8), (0.08, 0.5, 1.6), 0.4, n=4)]
        for k in range(6):
            b.append(tb("paint_red", [(1.45 * s - 0.36 + (k % 3) * 0.36, 1.68 - (k // 3) * 0.42, -0.62), (1.45 * s - 0.36 + (k % 3) * 0.36, 1.68 - (k // 3) * 0.42, -0.5), (1.45 * s - 0.36 + (k % 3) * 0.36, 1.68 - (k // 3) * 0.42, -0.28)], [0.13, 0.13, 0.01], 12))
        b += bolts([(2.28 * s, 0.5, z) for z in (-1.6, 0.2, 1.4)], 0.09, (0.5, 1, 1))
    b += [tb("metal_frame", [(-0.95, 1.95, 2.05), (0.95, 1.95, 2.05)], [0.06, 0.06], 10)]
    t.add("hull", b)
    t.pair("arm", [el("dark_trim", (0, 0, 0), (0.62, 0.62, 0.62)), rg("metal_frame", (0.1, 0, 0), (1, 0, 0), 0.5, 0.12, 28), hl(lambda x, y, z: "paint_red" if 0.2 < z < 0.45 else "paint_krell", [(-0.3, (0, 0.36, 0.36)), (0.2, (0, 0.5, 0.48)), (1.4, (0, 0.48, 0.46)), (2.0, (0, 0.34, 0.34))], 4.0, 0.16, 28), cy("metal_frame", (0, 0, 1.9), (0, 0, 3.3), 0.24, 0.2, 24), rg("dark_trim", (0, 0, 2.3), (0, 0, 1), 0.24, 0.06, 24), rg("dark_trim", (0, 0, 2.6), (0, 0, 1), 0.23, 0.06, 24), cy("steel_drill", (0, 0, 3.15), (0, 0, 3.4), 0.32, 0.35, 24), cy("glow_vent", (0, 0, 3.38), (0, 0, 3.41), 0.2, 0.2), tb("rubber_hose", [(0.2, 0.4, -0.1), (0.4, 0.7, 0.8), (0.15, 0.3, 1.9)], [0.08] * 3, 8)])
    for part, q in zip(("thigh_r", "shin_r", "foot_r"), mech.hung(2.35, 4.77, 0.55, 0.60, "paint_krell", "paint_red")):
        t.add(part, q)
    t.add("drone", [el("paint_krell", (0, 0.05, 0), (0.6, 0.42, 0.6), 24, 14), cy("dark_trim", (0, -0.1, 0), (0, 0.04, 0), 0.72, 0.74, 32), cy("metal_frame", (0, -0.25, 0), (0, -0.1, 0), 0.4, 0.55), el("glow_blue", (0, -0.33, 0), (0.24, 0.16, 0.24), 18, 10), bx("metal_frame", (0, 0.42, 0), (0.3, 0.16, 0.3), 0.5)] + [bx("metal_frame", (0.85 * s, 0.05, 0), (0.55, 0.06, 0.3), 0.5, (0, 0, 12 * s)) for s in (1, -1)])
    t.done(1.0, {"hull": (0, 5.2, 0), "arm_r": (2.6, 5.1, 0.8), "arm_l": (-2.6, 5.1, 0.8), "thigh_r": (4.6, 7.0, 0), "shin_r": (6.4, 7.0, 0), "foot_r": (6.4, 1.0, 0), "drone": (5.5, 9, 0)}, ((0, 3.6, 0.5), 19.0, -34))

if want("warden"):
    t = Boss("boss_warden")
    b = [tb("ice_crystal", [(0, -2.05, 0), (0, -0.7, 0), (0, -0.45, 0)], [0.02, 0.92, 1.12], 6), tb("ice_crystal", [(0, 0.45, 0), (0, 0.75, 0), (0, 2.05, 0)], [1.12, 0.92, 0.02], 6)]
    for k in range(6):
        a = k * math.pi / 3 + math.pi / 6
        c, s = math.cos(a), math.sin(a)
        b += [tb("brass_trim", [(c * 1.12, -0.5, s * 1.12), (c * 1.28, 0, s * 1.28), (c * 1.12, 0.5, s * 1.12)], [0.09, 0.13, 0.09], 8), tb("ice_crystal", [(c * 0.95, 0.7, s * 0.95), (c * 1.5, 1.5, s * 1.5)], [0.22, 0.01], 5), tb("ice_crystal", [(c * 0.95, -0.7, s * 0.95), (c * 1.35, -1.35, s * 1.35)], [0.18, 0.01], 5)]
    b += [rg("brass_trim", (0, 0.5, 0), (0, 1, 0), 1.08, 0.08, 36, 8), rg("brass_trim", (0, -0.5, 0), (0, 1, 0), 1.08, 0.08, 36, 8)]
    # the mask: a calm Builder face with a tall crown
    span((-1.3, -0.9, 0.6), (1.3, 2.4, 1.9))

    def mask(Q):
        m = sym(Q)
        d = smax(smin(ell(m, (0, 0.52, 1.08), (0.62, 0.68, 0.36)), ell(m, (0, 0.02, 1.12), (0.42, 0.52, 0.32)), 0.12), 1.02 - m[:, 2], 0.04)
        d = smin(d, chain(m, [(0.06, 0.70, 1.41), (0.26, 0.78, 1.38), (0.50, 0.66, 1.24)], [0.055, 0.060, 0.040], 0.03), 0.05)
        d = smin(d, chain(m, [(0, 0.72, 1.42), (0, 0.38, 1.47), (0, 0.20, 1.52)], [0.050, 0.060, 0.085], 0.03), 0.05)
        d = smin(d, ell(m, (0.33, 0.24, 1.29), (0.16, 0.12, 0.12)), 0.08)
        d = smin(d, chain(m, [(0, 0.00, 1.45), (0.12, -0.01, 1.42)], [0.045, 0.030], 0.02), 0.04)
        d = smax(d, -ell(m, (0.27, 0.53, 1.44), (0.185, 0.055, 0.14)), 0.02)
        d = groove(d, m[:, 1] + 0.055 + 0.25 * m[:, 0] ** 2, 0.012, 0.030)
        return groove(d, np.abs(m[:, 0] - 0.30 - 0.35 * (0.3 - m[:, 1])) + np.maximum(m[:, 1] - 0.42, 0) * 3, 0.010, 0.018)

    def crown(Q):
        m = sym(Q)
        d = smax(np.abs(ell(m, (0, 0.60, 1.06), (0.70, 0.80, 0.42))) - 0.035, np.maximum(0.98 - m[:, 1], 0.78 - m[:, 2]), 0.02)
        for x, h in ((0.0, 0.95), (0.28, 0.72), (0.52, 0.46)):
            p, _ = blade(m, [(x, 1.12 - 0.35 * x, 1.22 - 0.35 * x), (x * 1.25, 1.12 + 0.55 * h, 1.24 - 0.35 * x), (x * 1.55, 1.12 + h, 1.10 - 0.35 * x)], [0.10, 0.085, 0.01], [0.04, 0.035, 0.01], X)
            d = np.minimum(d, p)
        ear, _ = blade(m, [(0.60, 0.55, 1.05), (0.80, 0.70, 0.98), (0.98, 1.05, 0.90)], [0.13, 0.11, 0.015], [0.04, 0.035, 0.01], (0, 1, 0))
        return np.minimum(np.minimum(d, ear), hoop(m, (0.61, 0.50, 1.06), X, 0.10, 0.030))
    b += [piece("brass_trim", mask, 3000, 0.019, 0.045), piece("enamel_white", crown, 2400, 0.019, 0.045), piece("glow_blue", lambda Q: np.minimum(ell(sym(Q), (0.27, 0.53, 1.325), (0.16, 0.05, 0.05)), ell(Q, (0, 0.98, 1.38), (0.075, 0.11, 0.06))), 500, 0.014, 0.04), piece("dark_trim", lambda Q: ell(Q, (0, 0.40, 1.02), (0.52, 0.70, 0.22)), 400, 0.03, 0.05)]
    t.add("core", b)
    span((-1.7, -1.7, -1.4), (1.5, 1.1, 1.3))

    def facets(Q, d, f=2.3, k=0.055):
        """Cuts flat crystal faces into a rounded form."""
        n = np.round(noise3(Q, f) * 3.0) / 3.0
        return d + k * n

    def palm(Q):
        d = box(Q, (0, 0.02, -0.05), (0.74, 0.46, 0.56), 0.24)
        d = smin(d, box(Q, (0, -0.22, 0.30), (0.70, 0.26, 0.30), 0.16), 0.12)
        spine = np.min(np.stack([cap(Q, (x, 0.35, -0.10), (x * 1.35, 0.78 + 0.18 * (1 - abs(x)), -0.45), 0.17, 0.01) for x in (-0.5, 0.0, 0.5)]), axis=0)
        return facets(Q, np.minimum(d, spine))

    def digits(Q):
        d = np.full(len(Q), 1e9)
        for i in range(4):
            x = -0.54 + i * 0.36
            L = (0.92, 1.05, 1.0, 0.86)[i]
            d = np.minimum(d, box(Q, (x, -0.42 - 0.24 * L, 0.50), (0.155, 0.215 * L, 0.175), 0.07, [X, V(0, 0.97, 0.24), V(0, -0.24, 0.97)]))
            d = np.minimum(d, box(Q, (x, -0.42 - 0.62 * L, 0.36), (0.140, 0.200 * L, 0.155), 0.06, [X, V(0, 0.79, 0.61), V(0, -0.61, 0.79)]))
            d = np.minimum(d, cap(Q, (x, -0.42 - 0.74 * L, 0.26), (x, -0.42 - 1.02 * L, -0.04), 0.125, 0.01))
        th_ = np.minimum(box(Q, (-0.90, -0.12, 0.42), (0.17, 0.26, 0.19), 0.07, [V(0.85, 0.53, 0), V(-0.53, 0.85, 0), Z]), box(Q, (-1.00, -0.55, 0.52), (0.15, 0.24, 0.165), 0.06, [V(0.99, -0.1, 0), V(0.1, 0.99, 0), Z]))
        th_ = np.minimum(th_, cap(Q, (-1.00, -0.70, 0.50), (-0.90, -1.05, 0.44), 0.125, 0.01))
        return facets(Q, np.minimum(d, th_), 3.1, 0.035)

    def gilt(Q):
        cuff = np.minimum(hoop(Q, (0, 0.08, -0.66), Z, 0.47, 0.095, 0.12), hoop(Q, (0, 0.08, -0.86), Z, 0.40, 0.06, 0.08))
        plate_ = smax(np.abs(box(Q, (0, 0.02, -0.05), (0.74, 0.46, 0.56), 0.24)) - 0.055, np.maximum(0.30 - Q[:, 1], np.abs(Q[:, 2] + 0.02) - 0.20), 0.03)
        kn = np.full(len(Q), 1e9)
        for i in range(4):
            x = -0.54 + i * 0.36
            kn = np.minimum(kn, ell(Q, (x, -0.40, 0.47), (0.185, 0.145, 0.185)))
            kn = np.minimum(kn, disc(Q, (x, -0.80 * (0.95 if i in (0, 3) else 1.0), 0.50), X, 0.085, 0.16, 0.03))
        kn = np.minimum(kn, ell(Q, (-0.80, 0.10, 0.36), (0.20, 0.17, 0.20)))
        return np.min(np.stack([cuff, plate_, kn]), axis=0)
    h = [piece("ice_crystal", palm, 1500, 0.032, 0.07), piece("ice_crystal", digits, 2600, 0.026, 0.06), piece("brass_trim", gilt, 2600, 0.026, 0.06), piece("glow_blue", lambda Q: np.minimum(ell(Q, (0, 0.50, -0.02), (0.22, 0.08, 0.16)), box(Q, (0, 0.17, 0.0), (0.76, 0.028, 0.58), 0.02)), 500, 0.022, 0.05)]
    th = []
    t.pair("hand", h + th)
    t.done(0.6, {"core": (0, 3, 0), "hand_r": (2.4, 2.2, 1), "hand_l": (-2.4, 2.2, 1)}, ((0, 2.7, 0), 9.0, -28))

if want("magmaw"):
    t = Boss("boss_magmaw")
    sg = [el("glow_magma", (0, -0.12, 0), (0.86, 0.74, 0.9), 22, 14), rk((0, -0.75, 0), (1.1, 0.4, 1.3), sd=2.0, mat="basalt_hide", b=0.5)]
    for k in range(9):
        a = -0.6 + k * (math.pi + 1.2) / 8
        sg.append(el("basalt_hide", (math.cos(a) * 0.78, math.sin(a) * 0.68, 0.0), (0.36, 0.36, 0.62), 10, 8, 0.4, 5.0, (0, 0, math.degrees(a)), k * 2.0))
    sg += [tb("chitin_plate", [(0, 0.78, 0.3), (0, 1.25, -0.1), (0, 1.42, -0.55)], [0.3, 0.16, 0.01], 8, 0.4, (1, 0, 0))] + [tb("chitin_plate", [(0.62 * s, 0.6, 0.25), (1.0 * s, 0.95, -0.15), (1.12 * s, 1.0, -0.5)], [0.2, 0.1, 0.01], 8, 0.5) for s in (1, -1)]
    t.add("segment", sg)
    hd = [el("basalt_hide", (0, 0.15, -0.1), (1.85, 1.25, 2.0), 34, 22, 0.22, 1.4), el("basalt_hide", (0, 0.1, 1.5), (1.35, 0.72, 1.35), 28, 18, 0.22, 1.8, seed=4), el("chitin_plate", (0, 0.95, 0.3), (1.35, 0.5, 1.6), 24, 14, 0.2, 2.0), el("chitin_plate", (0, 0.6, 1.75), (0.8, 0.35, 0.9), 20, 12, 0.2, 2.0)]
    for s in (1, -1):
        hd += [tb("chitin_plate", [(1.0 * s, 0.95, -0.6), (1.7 * s, 1.7, -1.3), (1.75 * s, 2.7, -1.9), (1.3 * s, 3.4, -1.7)], [0.52, 0.4, 0.22, 0.02], 14), tb("chitin_plate", [(1.45 * s, 0.2, -0.7), (2.4 * s, 0.3, -1.4), (2.8 * s, 0.7, -2.1)], [0.36, 0.2, 0.02], 10), tb("basalt_hide", [(0.35 * s, 0.95, 1.55), (0.9 * s, 0.98, 1.5), (1.3 * s, 0.7, 1.1)], [0.2, 0.26, 0.16], 10),
               tb("glow_magma", [(1.5 * s, 0.35, 1.2), (1.72 * s, 0.1, 0.5), (1.78 * s, 0.05, -0.3)], [0.06, 0.1, 0.05], 8), el("glow_magma", (0.4 * s, 0.35, 2.72), (0.14, 0.1, 0.12), 12, 8)]
        hd += [tb("bone_tooth", [(x * s, -0.35, z), (x * 0.97 * s, -1.0 if k == 0 else -0.8, z + 0.05)], [0.15 if k == 0 else 0.11, 0.01], 8) for k, (x, z) in enumerate(((0.55, 2.55), (0.95, 2.15), (1.15, 1.7), (1.25, 1.2), (0.18, 2.72)))]
    t.add("head", hd)
    t.add("jaw", [el("basalt_hide", (0, -0.4, 1.25), (1.3, 0.5, 1.6), 28, 16, 0.22, 1.8), el("glow_magma", (0, -0.12, 1.3), (1.0, 0.24, 1.25), 20, 10)] + [tb("bone_tooth", [(x, -0.1, z), (x, 0.45, z + 0.06)], [0.12, 0.01], 8) for x, z in ((-0.95, 1.7), (-0.6, 2.35), (0, 2.6), (0.6, 2.35), (0.95, 1.7))])
    co = [rg("paint_krell", (0, 0, 0), (0, 0, 1), 1.82, 0.27, 48, 10, 1.5, 4), rg("dark_trim", (0, 0, 0.36), (0, 0, 1), 1.95, 0.12, 48, 8), rg("dark_trim", (0, 0, -0.36), (0, 0, 1), 1.95, 0.12, 48, 8), bx("dark_trim", (0, -2.05, 0), (1.1, 0.7, 0.8), 0.4, n=6), bx("metal_frame", (0, -2.42, 0), (0.7, 0.2, 0.5), 0.4), el("glow_red", (0, -2.3, 0.4), (0.22, 0.14, 0.1), 14, 8)]
    co += [bx("dark_trim", (math.cos(a) * 1.98, math.sin(a) * 1.98, 0), (0.34, 0.2, 0.6), 0.4, (0, 0, math.degrees(a)), 4) for a in [k * math.pi / 8 for k in range(16)]]
    t.add("collar", co)
    t.add("spike", [cy("dark_trim", (0, -0.1, 0), (0, 0.5, 0), 0.5, 0.42, 24), rg("metal_frame", (0, 0.5, 0), (0, 1, 0), 0.4, 0.08, 28), tb("paint_krell", [(0, 0.45, 0), (0, 0.8, 0), (0, 1.75, 0), (0, 2.0, 0)], [0.3, 0.34, 0.12, 0.02], 8), rg("dark_trim", (0, 1.0, 0), (0, 1, 0), 0.3, 0.05, 24, 6)])
    t.done(1.2, {"head": (0, 0, 0), "jaw": (0, -0.4, -0.3), "collar": (0, 0, -1.9), "spike": (0, 2.0, -1.9)}, ((0, 0.2, 0.2), 10.5, -38))

if want("ascendant"):
    t = Boss("boss_ascendant")
    span((-2.9, -2.6, -2.6), (2.9, 3.4, 2.6))

    def bowl(Q):
        a = np.arctan2(Q[:, 2], Q[:, 0])
        petals = 0.10 * np.abs(np.cos(a * 4))
        d = smax(ell(Q, (0, -0.60, 0), (2.12, 1.25, 2.02)) + petals * np.clip(-Q[:, 1] * 0.8 + 0.3, 0, 1), Q[:, 1] + 0.02, 0.06)
        d = smax(d, -ell(Q, (0, 0.10, 0.10), (1.45, 0.62, 1.40)), 0.06)
        keel, _ = blade(Q, [(0, -1.5, 1.1), (0, -2.05, 0.1), (0, -1.75, -1.4)], [0.34, 0.42, 0.10], [0.12, 0.13, 0.05], (0, 1, 0))
        return smin(d, keel, 0.15)

    def throne(Q):
        m = sym(Q)
        back = box(m, (0, 0.85, -1.18), (0.78, 1.15, 0.17), 0.14, [X, V(0, 0.995, -0.10), V(0, 0.10, 0.995)])
        wing, _ = blade(m, [(0.55, 0.25, -1.05), (1.15, 1.10, -1.20), (1.45, 2.20, -1.55)], [0.42, 0.46, 0.04], [0.09, 0.08, 0.03], (0.8, -0.5, 0.2))
        side = box(m, (0.98, 0.22, -0.15), (0.20, 0.26, 0.82), 0.12)
        return smin(np.minimum(back, side), wing, 0.10)

    def gilt(Q):
        m = sym(Q)
        a, r = np.arctan2(Q[:, 2], Q[:, 0]), np.hypot(Q[:, 0], Q[:, 2])
        rim = np.sqrt((r - 1.98 + 0.05 * np.abs(np.cos(a * 4))) ** 2 + ((Q[:, 1] + 0.02) * 0.8) ** 2) - 0.13
        arch_ = chain(m, [(1.72, 0.0, 0.62), (1.95, 0.95, 0.15), (1.45, 2.05, -0.75), (0.45, 2.55, -1.25), (0.0, 2.62, -1.32)], [0.13, 0.11, 0.10, 0.09, 0.10], 0.05)
        ribs = np.min(np.stack([chain(Q, [(math.cos(k * math.pi / 4 + 0.39) * 2.0, -0.2, math.sin(k * math.pi / 4 + 0.39) * 1.9), (math.cos(k * math.pi / 4 + 0.39) * 1.62, -1.15, math.sin(k * math.pi / 4 + 0.39) * 1.55), (math.cos(k * math.pi / 4 + 0.39) * 0.75, -1.78, math.sin(k * math.pi / 4 + 0.39) * 0.72)], [0.085, 0.075, 0.06], 0.03) for k in range(8)]), axis=0)
        crest = np.minimum(hoop(Q, (0, 2.15, -1.32), Z, 0.34, 0.075, 0.09), hoop(Q, (0, -1.62, 0), Y, 0.72, 0.11, 0.13))
        arms_ = np.minimum(hoop(m, (0.98, 0.30, 0.62), X, 0.17, 0.055, 0.09), ball(m, (0, 2.78, -1.32), 0.14))
        return np.min(np.stack([rim, arch_, ribs, crest, arms_]), axis=0)
    b = [piece("enamel_white", bowl, 3800, 0.055, 0.12), piece("enamel_white", throne, 2200, 0.045, 0.1), piece("brass_trim", gilt, 5200, 0.038, 0.1),
         piece("leather_seat", lambda Q: np.minimum(box(Q, (0, 0.90, -1.00), (0.58, 0.95, 0.10), 0.09) + 0.02 * np.abs(np.sin(Q[:, 0] * 8)), box(Q, (0, 0.05, -0.45), (0.62, 0.12, 0.55), 0.09)), 900, 0.045, 0.1),
         piece("glow_blue", lambda Q: np.min(np.stack([ell(Q, (0, 2.15, -1.32), (0.24, 0.24, 0.10)), ell(sym(Q), (0.98, 0.46, 0.45), (0.11, 0.05, 0.14)), disc(Q, (0, -1.72, 0), Y, 0.60, 0.08, 0.03)]), axis=0), 500, 0.035, 0.09)]
    t.add("frame", b)
    t.add("blade", [tb("ice_crystal", [(0, 0.55, 0), (0, 1.4, 0), (0, 3.2, 0), (0, 4.9, 0)], [0.12, 0.42, 0.3, 0.01], 6, 0.35, (0, 0, 1)), bx("brass_trim", (0, 0.55, 0), (0.42, 0.5, 0.3), 0.45), tb("glow_blue", [(0, 0.9, 0.0), (0, 4.2, 0.0)], [0.055, 0.01], 6), rg("brass_trim", (0, 1.0, 0), (0, 1, 0), 0.24, 0.05, 20, 6)])
    t.pair("arm", [el("dark_trim", (0, 0, -0.4), (0.42, 0.42, 0.42)), hl(lambda x, y, z: "brass_trim" if y > 0.24 or 1.35 < z < 1.5 else "enamel_white", [(-0.6, (0, 0.22, 0.22)), (-0.2, (0, 0.4, 0.38)), (0.9, (0, 0.42, 0.4)), (1.7, (0, 0.28, 0.28))], 3.0, 0.15, 28), rg("brass_trim", (0, 0, 1.72), (0, 0, 1), 0.27, 0.07, 28), tb("ice_crystal", [(0, 0, 1.6), (0, 0, 1.85), (0, 0, 2.3)], [0.2, 0.26, 0.01], 6), *[tb("brass_trim", [(math.cos(a) * 0.3, math.sin(a) * 0.3, 1.6), (math.cos(a) * 0.42, math.sin(a) * 0.42, 1.95), (math.cos(a) * 0.2, math.sin(a) * 0.2, 2.35)], [0.06, 0.05, 0.01], 7) for a in (0.5, 2.6, 4.7)]])
    t.done(0.8, {"frame": (0, 0, 0), "arm_r": (2, -0.3, 0.4), "arm_l": (-2, -0.3, 0.4), "blade": (0, 0.6, -1.2)}, ((0, 0.7, 0), 10.5, -30))

if want("titan"):
    t = Boss("boss_titan")

    def courses(Q, d, h, deep, seed=0.0):
        """Cuts the joints of big fitted blocks into a stone face."""
        row = np.floor(Q[:, 1] / h)
        d = d + deep * np.exp(-((Q[:, 1] / h - np.round(Q[:, 1] / h)) * h / (0.045 * h)) ** 2)
        a = Q[:, 0] + Q[:, 2] * 0.8 + (row * 0.63 + seed) * h
        w = h * 1.7
        return d + deep * np.exp(-((a / w - np.round(a / w)) * w / (0.045 * h)) ** 2)

    def worn(Q, k=0.05, f=0.9):
        return k * noise3(Q, f) + 0.5 * k * noise3(Q + 7.0, f * 2.6)

    span((-6.0, -0.4, -3.4), (6.0, 7.2, 3.8))

    def leg_stone(Q):
        m = sym(Q)
        k = 1.0 + 0.10 * np.clip((3.2 - m[:, 1]) / 3.0, 0, 1.2)
        q = np.stack([(m[:, 0] - 2.6) / k, m[:, 1], (m[:, 2] + 0.5) / k], axis=1)
        d = box(q, (0, 2.35, 0), (1.50, 2.35, 1.55), 0.42)
        d = smin(d, box(q, (0, 5.15, 0), (1.35, 0.85, 1.35), 0.40), 0.35)
        shin, _ = blade(m, [(2.6, 1.3, 1.25), (2.6, 2.6, 1.45), (2.6, 3.9, 1.20)], [1.02, 1.12, 0.70], [0.42, 0.46, 0.36], X)
        d = smin(courses(Q, d, 1.18, 0.10), shin, 0.12)
        toes = np.min(np.stack([box(m, (2.6 + 1.0 * k_, 0.42, 1.55), (0.44, 0.46, 0.95), 0.24) for k_ in (-1, 0, 1)]), axis=0)
        return smax(np.minimum(d, toes) + worn(Q), 0.0 - m[:, 1], 0.05)

    def leg_brass(Q):
        m = sym(Q)
        q = m - V(2.6, 0, -0.5)
        r = (np.abs(q[:, 0]) ** 4 + np.abs(q[:, 2]) ** 4) ** 0.25
        bands = np.min(np.stack([np.sqrt((r - R) ** 2 + ((q[:, 1] - y) / 1.7) ** 2) - 0.19 for y, R in ((4.42, 1.58), (0.98, 1.78))]), axis=0)
        cap_ = smax(ell(m, (2.6, 4.45, 1.25), (0.92, 1.02, 0.72)), -ell(m, (2.6, 4.45, 0.9), (0.80, 0.90, 0.60)), 0.05)
        return np.minimum(bands, np.minimum(cap_, studs([(2.6 + 1.05, 0.98, 1.38), (2.6 - 1.05, 0.98, 1.38), (2.6, 0.98, 1.42)], 0.17)(Q)))
    t.add("legs", [piece("glyph_stone", leg_stone, 7000, 0.125, 0.3), piece("brass_trim", leg_brass, 3400, 0.085, 0.3)])

    span((-9.0, -1.2, -5.2), (9.0, 10.6, 4.4))

    def trunk(Q):
        m = sym(Q)
        up = np.clip((Q[:, 1] - 1.0) / 6.0, 0, 1)
        d = smin(box(m, (0, 0.55, 0), (2.75, 1.25, 1.85), 0.5), box(m, (0, 3.1, 0), (3.45, 2.2, 2.25), 0.7), 0.6)
        chest = box(m, (0, 6.55, -0.1), (4.55, 1.95, 2.45), 0.75)
        d = courses(Q, smin(d, chest, 0.7), 1.45, 0.12, 0.4)
        pec = box(m, (2.25, 6.75, 2.05), (1.95, 1.35, 0.75), 0.45, [V(0.98, 0.17, 0), V(-0.17, 0.98, 0), Z])
        abs_ = np.min(np.stack([box(m, (0.98, 1.55 - 1.02 * k, 1.80), (0.86, 0.43, 0.42), 0.20) for k in (0, 1)]), axis=0)
        d = smin(np.minimum(smin(d, pec, 0.12), 1e9), abs_, 0.10)
        d = smax(d, -disc(Q, (0, 4.2, 2.75), Z, 1.72, 0.85, 0.12), 0.10)
        return d + worn(Q, 0.06, 0.6)

    def shoulders(Q):
        m = sym(Q)
        a = math.radians(-14)
        ax = [V(math.cos(a), math.sin(a), 0), V(-math.sin(a), math.cos(a), 0), Z]
        d = np.full(len(Q), 1e9)
        for k in range(3):
            d = np.minimum(d, smax(ell(m, (5.55 + 0.32 * k, 7.15 - 0.95 * k, 0), (2.55 - 0.12 * k, 2.05, 2.70 - 0.14 * k)), np.abs((m - V(5.55, 7.85 - 1.12 * k, 0)) @ ax[1]) - 0.66, 0.12))
        horn = np.min(np.stack([cap(m, (5.6 + 0.5 * k, 8.4, -1.2 + 1.2 * k), (6.2 + 0.7 * k, 10.0 - 0.3 * abs(k - 1), -1.6 + 1.5 * k), 0.46, 0.05) for k in (0, 1, 2)]), axis=0)
        return np.minimum(d, horn) + worn(Q, 0.08, 0.7)

    def trunk_brass(Q):
        m = sym(Q)
        core_ = hoop(Q, (0, 4.2, 2.62), Z, 1.92, 0.27, 0.36)
        a = np.arctan2(Q[:, 1] - 4.2, Q[:, 0])
        k = np.round((a - math.pi / 8) / (math.pi / 4)) * (math.pi / 4) + math.pi / 8
        keys = box(np.stack([np.cos(a - k) * np.hypot(Q[:, 0], Q[:, 1] - 4.2), np.sin(a - k) * np.hypot(Q[:, 0], Q[:, 1] - 4.2), Q[:, 2]], axis=1), (2.28, 0, 2.55), (0.42, 0.20, 0.30), 0.09)
        q = np.stack([m[:, 0] / 1.45, m[:, 2]], axis=1)
        r = (np.abs(q[:, 0]) ** 4 + np.abs(q[:, 1]) ** 4) ** 0.25
        belt_ = np.sqrt((r - 1.98) ** 2 + ((Q[:, 1] - 2.12) / 1.5) ** 2) - 0.20
        collar = smax(box(m, (0, 8.42, 0.0), (2.85, 0.34, 2.15), 0.18), -box(m, (0, 8.6, 0.0), (2.2, 0.5, 1.5), 0.2), 0.05)
        brace, _ = blade(m, [(1.35, 5.75, 2.75), (2.6, 7.0, 3.05), (3.9, 8.15, 2.35)], [0.30, 0.34, 0.26], [0.20, 0.20, 0.18], (0.7, -0.7, 0))
        epaulet = np.minimum(hoop(m, (4.25, 6.75, 0), (1, 0.12, 0), 2.22, 0.24, 0.30), 1e9)
        stacks = np.min(np.stack([hoop(m, (1.7, y, -3.35), Y, 0.86, 0.13, 0.17) for y in (6.6, 8.0, 9.55)]), axis=0)
        return np.min(np.stack([core_, keys, belt_, collar, brace, epaulet, stacks]), axis=0)

    def furnace(Q):
        m = sym(Q)
        d = smax(cap(m, (1.7, 5.4, -3.3), (1.7, 9.2, -3.35), 0.82), Q[:, 1] - 9.72, 0.08)
        d = smax(d, -cap(m, (1.7, 8.6, -3.35), (1.7, 11.0, -3.35), 0.62), 0.05)
        d = np.minimum(d, box(Q, (0, 5.6, -2.75), (2.4, 1.6, 0.75), 0.35) + 0.07 * np.sign(np.sin(Q[:, 1] * 9)) * 0.5)
        return np.minimum(d, hoop(Q, (0, 4.2, 2.55), Z, 1.58, 0.17, 0.24))
    t.add("torso", [piece("glyph_stone", trunk, 9000, 0.15, 0.4), piece("rock_stone", shoulders, 6000, 0.13, 0.4), piece("brass_trim", trunk_brass, 7000, 0.095, 0.4), piece("dark_trim", furnace, 2600, 0.12, 0.4)])

    span((-3.4, -12.6, -2.8), (3.4, 1.8, 4.2))

    def arm_stone(Q):
        d = courses(Q, smin(ell(Q, (0, -0.7, 0), (1.25, 1.35, 1.30)), box(Q, (0, -2.75, 0.02), (1.02, 1.65, 1.02), 0.38), 0.4), 1.05, 0.08)
        t_ = np.clip((-5.0 - Q[:, 1]) / 3.2, 0, 1)
        q = np.stack([Q[:, 0] / (1.0 + 0.24 * t_), Q[:, 1], (Q[:, 2] - 0.62) / (1.0 + 0.24 * t_)], axis=1)
        fore = courses(Q, box(q, (0, -6.65, 0), (1.12, 1.75, 1.15), 0.36), 1.15, 0.09, 0.3)
        plate, _ = blade(Q, [(0, -5.1, 1.75), (0, -6.6, 2.12), (0, -8.0, 2.15)], [0.72, 0.86, 0.80], [0.30, 0.32, 0.26], X)
        return np.minimum(d, smin(fore, plate, 0.10)) + worn(Q, 0.05, 0.9)

    def fist(Q):
        d = box(Q, (0, -9.35, 0.75), (1.38, 1.05, 1.25), 0.45)
        for k in range(4):
            x = -1.02 + 0.68 * k
            f = np.minimum(box(Q, (x, -9.45, 1.95), (0.33, 0.58, 0.50), 0.20), box(Q, (x, -10.25, 1.55), (0.32, 0.50, 0.55), 0.20))
            d = smin(d, f, 0.06)
        d = smin(d, chain(Q, [(-1.45, -8.9, 1.0), (-1.72, -9.55, 1.75), (-1.15, -10.0, 2.35)], [0.50, 0.44, 0.38], 0.1), 0.08)
        return d + worn(Q, 0.06, 1.0)

    def arm_brass(Q):
        elbow = np.minimum(disc(Q, (0, -4.72, 0.18), X, 0.80, 1.22, 0.10), disc(Q, (0, -4.72, 0.18), X, 0.46, 1.38, 0.08))
        cuffs = np.min(np.stack([np.sqrt(((np.abs(Q[:, 0]) ** 4 + np.abs(Q[:, 2] - zc) ** 4) ** 0.25 - R) ** 2 + ((Q[:, 1] - y) / 1.6) ** 2) - 0.17 for y, R, zc in ((-5.35, 1.22, 0.62), (-8.12, 1.50, 0.66), (-1.95, 1.12, 0.0))]), axis=0)
        kn = np.min(np.stack([ell(Q, (-1.02 + 0.68 * k, -8.98, 2.12), (0.29, 0.26, 0.28)) for k in range(4)]), axis=0)
        spikes = np.min(np.stack([cap(Q, (1.35, -5.9 - 0.85 * k, 0.62), (2.15, -5.55 - 0.85 * k, 0.55), 0.26, 0.03) for k in range(3)]), axis=0)
        return np.min(np.stack([elbow, cuffs, kn, spikes]), axis=0)
    t.pair("arm", [piece("glyph_stone", arm_stone, 5200, 0.10, 0.3), piece("rock_stone", fist, 3000, 0.10, 0.3), piece("brass_trim", arm_brass, 3400, 0.08, 0.3)])

    span((-3.6, -1.2, -3.0), (3.6, 6.4, 3.8))

    def skull(Q):
        m = sym(Q)
        d = smin(box(m, (0, 2.0, -0.1), (1.72, 1.65, 1.68), 0.55), box(m, (0, 0.55, 0.35), (1.28, 0.75, 1.32), 0.38), 0.3)
        cheek = box(m, (1.35, 1.25, 1.25), (0.42, 0.85, 0.75), 0.25)
        brow = box(m, (0.82, 2.92, 1.72), (0.95, 0.30, 0.55), 0.20, [V(0.97, 0.24, 0), V(-0.24, 0.97, 0), Z])
        nose, _ = blade(Q, [(0, 2.75, 1.85), (0, 1.9, 2.15), (0, 1.35, 2.30)], [0.24, 0.28, 0.36], [0.22, 0.26, 0.26], X)
        d = smin(smin(d, cheek, 0.12), np.minimum(brow, nose), 0.10)
        d = smax(d, -box(m, (0.92, 2.22, 2.05), (0.62, 0.27, 0.60), 0.12), 0.05)
        chin = np.min(np.stack([box(m, (x, 0.30 - 0.12 * k, 1.72), (0.24, 0.52, 0.26), 0.12) for k, x in enumerate((0.0, 0.55, 1.05))]), axis=0)
        return np.minimum(d, chin) + worn(Q, 0.045, 1.1)

    def helm(Q):
        m = sym(Q)
        cap_ = smax(np.abs(box(m, (0, 2.35, -0.12), (1.86, 1.62, 1.84), 0.60)) - 0.10, 3.05 - m[:, 1], 0.05)
        crest, _ = blade(Q, [(0, 3.2, 2.05), (0, 4.6, 1.25), (0, 5.05, -0.3), (0, 4.5, -1.9)], [0.42, 0.75, 0.80, 0.40], [0.20, 0.17, 0.16, 0.12], (0, 1, 0.35))
        horn = chain(m, [(1.75, 3.1, 0.1), (2.55, 3.6, 0.15), (2.95, 4.6, 0.35), (2.75, 5.6, 0.75)], [0.46, 0.42, 0.30, 0.05], 0.2) + 0.03 * np.sin(m[:, 1] * 11)
        ear = np.minimum(disc(m, (1.82, 1.95, 0.0), X, 0.72, 0.26, 0.08), disc(m, (1.82, 1.95, 0.0), X, 0.38, 0.40, 0.07))
        return np.min(np.stack([cap_, crest, horn, ear]), axis=0)

    def grille(Q):
        m = sym(Q)
        return np.minimum(box(m, (0, 2.22, 1.42), (1.45, 0.32, 0.30), 0.10), np.minimum(box(m, (0, 0.85, 1.62), (1.20, 0.20, 0.25), 0.08), cap(Q, (0, -0.9, 0), (0, 0.4, 0), 0.95)))
    t.add("head", [piece("glyph_stone", skull, 5200, 0.075, 0.2), piece("brass_trim", helm, 4600, 0.065, 0.2), piece("dark_trim", grille, 700, 0.085, 0.2)])
    t.done(2.5, {"legs": (0, 0, 0), "torso": (0, 6, 0), "arm_r": (5.8, 12.4, 0), "arm_l": (-5.8, 12.4, 0), "head": (0, 14.4, 0.4)}, ((0, 9, 0), 40.0, -28))

if want("executor"):
    t = Boss("boss_executor")
    b = [hl("hull_dark", [(-4.1, (0, 2.6, 1.0)), (-3.4, (0, 3.35, 1.3)), (0, (0, 3.6, 1.4)), (2.8, (0, 3.2, 1.25)), (4.1, (-0.2, 2.1, 0.8))], 4.5, 0.35, 48), belt("paint_krell", [(-4.1, (0, 2.6, 1.0)), (-3.4, (0, 3.35, 1.3)), (0, (0, 3.6, 1.4)), (2.8, (0, 3.2, 1.25)), (4.1, (-0.2, 2.1, 0.8))], 0.8, 0.22), belt("dark_trim", [(-4.1, (0, 2.6, 1.0)), (-3.4, (0, 3.35, 1.3)), (0, (0, 3.6, 1.4)), (2.8, (0, 3.2, 1.25)), (4.1, (-0.2, 2.1, 0.8))], -0.95, 0.16), bx("hull_dark", (0, 1.9, -1.2), (4.8, 1.6, 4.4), 0.35, n=8), bx("paint_krell", (0, 2.75, -1.3), (3.6, 0.3, 3.4), 0.4, n=6), rg("brass_trim", (0, 2.35, 2.4), (0, 1, 0), 1.95, 0.16, 48, 8), bx("leather_seat", (0, 2.5, 1.7), (1.0, 1.5, 0.35), 0.5, (-8, 0, 0)), el("dark_trim", (0, 1.9, 2.4), (1.9, 0.55, 1.6), 28, 12)]
    b[3] = ([Vector((p.x * 1.05, (p.y + 2.4) * 0.88 - 2.4, p.z)) for p in b[3][0]], b[3][1], b[3][2])
    for s in (1, -1):
        b += [cy("dark_trim", (1.5 * s, 2.4, -3.2), (1.6 * s, 4.0, -3.7), 0.32, 0.25), rg("brass_trim", (1.6 * s, 4.0, -3.7), (0, 1, -0.3), 0.26, 0.07, 24, 6), el("glow_lamp", (1.5 * s, 0.1, 3.85), (0.4, 0.28, 0.2), 18, 10), bx("glow_vent", (3.58 * s, -0.1, -0.8), (0.12, 0.6, 2.6), 0.4, n=4), bx("metal_frame", (3.5 * s, 0.6, 1.0), (0.9, 1.0, 1.6), 0.4)]
        b += bolts([(3.42 * s, 0.35, z) for z in (-2.8, 1.9)], 0.13, (0.5, 1, 1))
    b += [bx("brass_trim", (0, 0.35, 4.02), (1.5, 0.6, 0.14), 0.4, n=4)]
    # Chairwoman Crane's machine takes after her: a long bill, coat tails, folded wings over the guns, and legs that bend backwards
    def bill(Q, upper):
        z = Q[:, 2]
        u = np.clip((z - 3.3) / 5.3, 0, 1)
        cy_, w = -0.1 - 1.15 * u ** 1.8, 1.4 * (1 - u) ** 0.75 + 0.06
        h = (0.82 if upper else 0.5) * (1 - u) ** 0.7 + 0.06
        gap = 0.07 + 0.05 * (1 - u)
        y = Q[:, 1] - cy_
        y = y - gap if upper else -y - gap
        e = np.sqrt((Q[:, 0] / w) ** 2 + (np.maximum(y, 0) / h) ** 2) - 1
        d = np.maximum(np.maximum(e * np.minimum(w, h), -y), np.maximum(3.3 - z, z - 8.6)) * 0.7
        return groove(d, np.abs(Q[:, 0]) - 0.45 * w, 0.05, 0.05)

    def bands(Q):
        """Three gilt bands let into the bill, and a nostril on either side."""
        on = np.abs(bill(Q, True)) - 0.05
        rings = np.min(np.stack([np.maximum(on, np.abs(Q[:, 2] - z) - w) for z, w in ((4.35, 0.11), (5.4, 0.08), (6.35, 0.06))]), axis=0)
        P = sym(Q)
        return np.minimum(rings, np.maximum(on - 0.03, np.hypot((P[:, 2] - 4.9) / 2.4, P[:, 1] - 0.22) - 0.1))

    def plume(Q, root, tip, wide, up, sag=0.0):
        """One long plate, pointed at its end, with a rib down it."""
        r, e = np.array(root, float), np.array(tip, float)
        pts = [tuple(r + (e - r) * u + np.array([0, sag * math.sin(u * math.pi), 0])) for u in (0, 0.25, 0.5, 0.75, 1)]
        return blade(Q, pts, [wide * q for q in (0.7, 1.0, 1.0, 0.82, 0.18)], [0.1, 0.1, 0.09, 0.07, 0.04], up)[0]

    TAILS = [((0.34 + 0.62 * k, 0.55 - 0.16 * k, -3.7), (0.42 + 0.95 * k, -1.15 + 0.42 * k, -7.3 + 0.55 * k), 0.4) for k in range(3)]
    tails = lambda Q: np.min(np.stack([plume(sym(Q), a, e, w, (1, 0.22, 0), 0.5) for a, e, w in TAILS]), axis=0)

    def hems(Q):
        """Gilt ribs down the tails, and the two buttons at the small of the back."""
        P = sym(Q)
        out = [disc(P, (0.62, 0.72, -4.02), (0, 0.25, -1), 0.2, 0.1, 0.03), cap(P, (0.0, 0.5, -4.02), (2.3, 0.28, -3.72), 0.1)]
        for a, e, w in TAILS:
            r, e = np.array(a, float), np.array(e, float)
            q = [tuple(r + (e - r) * u + np.array([0, 0.5 * math.sin(u * math.pi) + 0.1, 0])) for u in (0.04, 0.3, 0.55, 0.8, 0.98)]
            out.append(chain(P, q, [0.07, 0.07, 0.06, 0.05, 0.03]))
        return np.min(np.stack(out), axis=0)

    def hips(Q):
        P = sym(Q)
        bar = np.minimum(cap(P, (0, -1.5, 0), (2.5, -1.5, 0), 0.55), box(P, (0, -1.3, 0), (1.5, 0.45, 1.5), 0.2))
        bar = groove(bar, P[:, 0] - 0.9, 0.05, 0.05)
        return np.minimum(bar, np.min(np.stack([cap(P, (0.5, -1.1, z), (1.7, -1.55, z * 0.3), 0.16) for z in (1.5, -1.5)]), axis=0))
    span((-4.2, -3.0, -8.0), (4.2, 2.0, 9.0))
    b += [piece("dark_trim", lambda Q: bill(Q, True), 4200, 0.05, 0.16), piece("dark_trim", lambda Q: bill(Q, False), 2400, 0.05, 0.16), piece("brass_trim", bands, 2600, 0.03, 0.1),
          piece("enamel_white", tails, 7000, 0.055, 0.15), piece("brass_trim", hems, 4200, 0.04, 0.12), piece("metal_frame", hips, 4200, 0.055, 0.16)]
    t.add("hull", b)

    WING = [((0.98, 0.62 - 0.22 * k, 1.35 - 0.12 * k), (1.32 - 0.03 * k, 1.35 - 0.78 * k, -5.6 + 0.75 * k), 0.42 - 0.015 * k) for k in range(5)]

    def wing(Q):
        d = np.min(np.stack([plume(Q, a, e, w, (0.12, 1, 0), 0.25) + 0.0 * k for k, (a, e, w) in enumerate(WING)]), axis=0)
        return np.minimum(d, ell(Q, (0.98, 0.2, 1.3), (0.3, 0.95, 0.95)))

    def wing_ribs(Q):
        out = [hoop(Q, (1.2, 0.2, 1.3), X, 0.62, 0.07), disc(Q, (1.27, 0.2, 1.3), X, 0.24, 0.08, 0.03)]
        for a, e, w in WING:
            r, e = np.array(a, float), np.array(e, float)
            out.append(chain(Q, [tuple(r + (e - r) * u + np.array([0.09, 0.25 * math.sin(u * math.pi), 0])) for u in (0.14, 0.4, 0.7, 0.97)], [0.06, 0.06, 0.05, 0.025]))
        return np.min(np.stack(out), axis=0)
    span((-0.6, -4.0, -6.4), (2.4, 2.6, 2.8))
    t.pair("cannon", [hl(lambda x, y, z: "paint_krell" if y > 0.45 else "hull_dark", [(-1.3, (0, 0.5, 0.5)), (-0.8, (0, 0.72, 0.68)), (0.8, (0, 0.72, 0.68)), (1.3, (0, 0.55, 0.5))], 4.0, 0.2, 28), *[q for x in (-0.35, 0.35) for q in (cy("metal_frame", (x, 0, 1.0), (x, 0, 2.9), 0.19, 0.16), cy("dark_trim", (x, 0, 2.75), (x, 0, 3.05), 0.24, 0.26), cy("glow_vent", (x, 0, 3.03), (x, 0, 3.07), 0.15, 0.15), rg("dark_trim", (x, 0, 1.5), (0, 0, 1), 0.2, 0.05, 20, 6))], bx("metal_frame", (-0.6, 0, 0), (0.6, 0.6, 0.9), 0.5), piece("enamel_white", wing, 7000, 0.055, 0.15), piece("brass_trim", wing_ribs, 3600, 0.035, 0.12)])

    # A leg hangs straight down from its hip: the game bends it.  Thigh 2.9 long, shin 3.2, and the ankle 0.72 above the sole
    TH, SH, AN = 2.9, 3.2, 0.72

    def drum(Q):
        """The feathered part of a crane's leg, in armour: deep at the hip and drawn in at the knee."""
        y = -Q[:, 1]
        r = np.interp(y, [-0.75, -0.3, 0.5, 1.4, 2.2, 2.6], [0.5, 0.92, 1.05, 0.86, 0.56, 0.46])
        r = r - 0.05 * np.clip(np.cos(y * math.tau / 0.62), 0, 1) ** 6 * (y > 0.4)
        d = (np.sqrt((Q[:, 0] / 0.82) ** 2 + ((Q[:, 2] + 0.1) / 1.05) ** 2) - r) * 0.72
        return smax(d, np.maximum(-0.75 - y, y - 2.6), 0.06)

    def garter(Q):
        y = -Q[:, 1]
        r = np.interp(y, [2.2, 2.6], [0.6, 0.52])
        band = np.maximum(np.abs(np.sqrt((Q[:, 0] / 0.82) ** 2 + ((Q[:, 2] + 0.1) / 1.05) ** 2) - r) * 0.8 - 0.06, np.abs(y - 2.42) - 0.13)
        cap_ = np.minimum(disc(Q, (0.86, 0, -0.05), X, 0.55, 0.12, 0.05), hoop(Q, (0.98, 0, -0.05), X, 0.36, 0.06))
        nuts = np.min(np.stack([ball(Q, (0.97, 0.46 * math.sin(a), -0.05 + 0.46 * math.cos(a)), 0.06) for a in np.arange(8) * math.tau / 8]), axis=0)
        return np.min(np.stack([band, cap_, nuts]), axis=0)

    def thigh_steel(Q):
        d = cap(Q, (0, -2.3, 0), (0, -TH, 0), 0.36)
        ram = np.minimum(cap(Q, (0, -0.9, 0.98), (0, -2.0, 0.62), 0.13), cap(Q, (0, -2.0, 0.62), (0, -2.75, 0.4), 0.075))
        return np.min(np.stack([d, ram, disc(Q, (0, -TH, 0), X, 0.44, 0.52, 0.05), disc(Q, (0, 0, 0), X, 0.6, 0.86, 0.06)]), axis=0)
    span((-1.4, -4.8, -1.8), (1.6, 1.2, 1.8))
    t.pair("thigh", [piece("hull_dark", drum, 5200, 0.045, 0.14), piece("brass_trim", garter, 3600, 0.034, 0.11), piece("metal_frame", thigh_steel, 3600, 0.04, 0.12)])

    def shin_bone(Q):
        rods = np.minimum(cap(sym(Q), (0.2, -0.2, -0.12), (0.12, -SH + 0.3, -0.1), 0.15, 0.13), cap(Q, (0, -0.1, 0.12), (0, -SH + 0.1, 0.06), 0.24, 0.2))
        ties = np.min(np.stack([box(Q, (0, -y, -0.02), (0.36, 0.07, 0.3), 0.04) for y in (0.75, 1.45, 2.15)]), axis=0)
        return np.min(np.stack([rods, ties, disc(Q, (0, 0, 0), X, 0.34, 0.6, 0.05), disc(Q, (0, -SH, 0), X, 0.34, 0.42, 0.05)]), axis=0)

    def greave(Q):
        """A scaled plate down the front, like the scales on a bird's shank."""
        y = -Q[:, 1]
        w = np.interp(y, [0.45, 0.8, 2.2, 2.75], [0.4, 0.46, 0.34, 0.26])
        lap = 0.07 * (((y - 0.45) / 0.33) % 1.0)
        d = np.sqrt((Q[:, 0] / w) ** 2 + ((Q[:, 2] - 0.12) / (w * 0.95 + lap)) ** 2) - 1
        return np.maximum(np.maximum(d * 0.3, np.abs(y - 1.6) - 1.17), 0.16 - Q[:, 2])

    def kneecap(Q):
        P = sym(Q)
        spur = chain(Q, [(0, 0.05, -0.3), (0, 0.35, -0.72), (0, 0.78, -0.98)], [0.3, 0.2, 0.03], 0.05)
        return np.minimum(spur, np.minimum(disc(P, (0.6, 0, 0), X, 0.27, 0.09, 0.03), disc(P, (0.42, -SH, 0), X, 0.22, 0.09, 0.03)))
    t.pair("shin", [piece("metal_frame", shin_bone, 4200, 0.034, 0.11), piece("paint_krell", greave, 3600, 0.032, 0.1), piece("brass_trim", kneecap, 2200, 0.032, 0.1)])

    TOES = [(0.0, 2.05), (0.52, 1.8), (-0.52, 1.8), (math.pi, 1.15)]

    def toes(Q):
        out = [ell(Q, (0, -0.08, 0), (0.4, 0.42, 0.42))]
        for a, L in TOES:
            s, c = math.sin(a), math.cos(a)
            pt = lambda u, y: (s * L * u, y, c * L * u)
            out.append(chain(Q, [pt(0.05, -0.1), pt(0.34, -0.2), pt(0.62, -0.5), pt(0.8, -0.54)], [0.28, 0.24, 0.2, 0.17], 0.05))
            out += [ell(Q, pt(u, y), (0.27, 0.24, 0.27)) for u, y in ((0.36, -0.22), (0.63, -0.47))]
        return np.min(np.stack(out), axis=0)

    def claws(Q):
        out = []
        for a, L in TOES:
            s, c = math.sin(a), math.cos(a)
            out.append(chain(Q, [(s * L * 0.76, -0.47, c * L * 0.76), (s * L * 0.93, -0.5, c * L * 0.93), (s * L * 1.06, -0.68, c * L * 1.06)], [0.2, 0.14, 0.03], 0.04))
            out.append(box(Q, (s * L * 0.62, -0.68, c * L * 0.62), (0.2, 0.05, 0.2), 0.03))
        return np.maximum(np.min(np.stack(out), axis=0), -AN - Q[:, 1])
    span((-1.8, -1.1, -1.9), (1.8, 0.8, 2.6))
    t.pair("foot", [piece("hull_dark", toes, 5200, 0.036, 0.12), piece("brass_trim", claws, 2600, 0.03, 0.1)])
    t.add("drone", [el("enamel_white", (0, 0.03, 0), (0.62, 0.44, 0.62), 28, 16), rg("brass_trim", (0, 0, 0), (0, 1, 0), 0.68, 0.09, 40, 8), rg("dark_trim", (0, 0, 0.5), (0, 0, 1), 0.23, 0.06, 26, 6), bx("dark_trim", (0, 0.45, -0.05), (0.2, 0.14, 0.4), 0.5)] + [tb("brass_trim", [(0.6 * s, 0.05, -0.1), (0.95 * s, 0.25, -0.3)], [0.06, 0.01], 7) for s in (1, -1)])
    pl = {"hull": (0, 6.5, 0), "cannon_r": (4.1, 7.1, 1), "cannon_l": (-4.1, 7.1, 1), "thigh_r": (2.4, 5.0, 0), "thigh_l": (-2.4, 5.0, 0), "shin_r": (4.4, 5.0, 0), "foot_r": (4.4, 1.8, 0), "drone": (7, 9.5, 0)}
    t.done(1.5, pl, ((0, 5.0, 0), 27.0, -38))

if want("liquidator"):
    t = Boss("boss_liquidator")
    span((-7.2, -3.4, -9.2), (7.2, 8.0, 12.6))
    LZ = [-7.8, -6.4, -1.0, 4.0, 7.5, 9.6, 11.2]
    LW = [3.7, 4.8, 5.1, 4.8, 3.6, 2.2, 0.9]
    LH = [1.05, 1.28, 1.34, 1.28, 1.05, 0.95, 0.55]
    LY = [0.0, 0.0, 0.0, 0.0, -0.05, -0.15, -0.05]

    def barge(Q):
        z = np.clip(Q[:, 2], LZ[0], LZ[-1])
        w, h, y = np.interp(z, LZ, LW), np.interp(z, LZ, LH), np.interp(z, LZ, LY)
        q = Q[:, 1] - y
        flare = w * (1.0 - 0.20 * np.clip(-q / 1.4, 0, 1) ** 1.5)       # the sides tuck in under the waterline
        d = np.maximum((np.abs(Q[:, 0]) - flare) * 0.9, np.abs(q) - h)
        d = smax(d, np.maximum(LZ[0] - Q[:, 2], Q[:, 2] - LZ[-1]), 0.35)
        d = smax(d, (np.abs(Q[:, 0]) - flare + np.abs(q) - h + 0.55) * 0.7071, 0.15)
        keel, _ = blade(Q, [(0, -1.3, 8.6), (0, -1.75, 3.0), (0, -1.75, -3.5), (0, -1.4, -7.2)], [0.35, 0.55, 0.60, 0.30], [0.28, 0.42, 0.42, 0.25], X)
        return smin(d, keel, 0.4)

    def mouth(Q):
        line = -0.42 - 0.030 * (Q[:, 2] - 11.0) + 0.05 * np.maximum(9.0 - Q[:, 2], 0) ** 1.4
        return np.maximum(np.maximum(np.abs(Q[:, 1] - line) - np.clip((Q[:, 2] - 6.2) * 0.16, 0.0, 0.42), 6.2 - Q[:, 2]), -barge(Q) - 0.55)

    def hull(Q):
        m = sym(Q)
        d = barge(Q)
        for z in (-5.2, -2.6, 0.2, 2.9, 5.4):
            d = groove(d, Q[:, 2] - z, 0.055, 0.09)
        d = groove(groove(d, np.where(np.abs(Q[:, 1]) < 1.0, Q[:, 1] + 0.62, 9.0), 0.05, 0.08), np.where(Q[:, 1] > 1.0, np.abs(Q[:, 0]) - 2.7, 9.0), 0.05, 0.07)
        d = smax(d, -mouth(Q), 0.05)
        tower = np.minimum(box(Q, (0, 2.35, -3.7), (1.85, 1.25, 1.65), 0.30), box(Q, (0, 3.95, -3.75), (1.35, 0.55, 1.15), 0.20))
        tower = groove(smax(tower, -box(Q, (0, 3.98, -2.5), (1.10, 0.23, 0.35), 0.08), 0.04), Q[:, 1] - 2.75, 0.05, 0.07)
        nose = smin(tower, box(Q, (0, 1.75, -1.6), (1.35, 0.55, 0.75), 0.25), 0.25)
        c = m - V(5.25, -0.15, 0)
        r = np.hypot(c[:, 0], c[:, 1])
        R = np.interp(Q[:, 2], [-8.2, -7.2, -5.5, -3.4, -2.4], [0.92, 1.12, 1.16, 1.02, 0.55])
        eng = smax(smax(r - R, np.maximum(-8.2 - Q[:, 2], Q[:, 2] + 2.4), 0.15), -smax(r - 0.78, Q[:, 2] + 7.3, 0.05), 0.05)
        eng = groove(groove(eng, Q[:, 2] + 6.4, 0.05, 0.08), Q[:, 2] + 4.4, 0.05, 0.08)
        return np.minimum(np.minimum(d, nose), eng)

    def yellow(Q):
        m = sym(Q)
        z = np.clip(Q[:, 2], LZ[0], LZ[-1])
        rail = np.maximum(np.maximum(np.abs(np.abs(Q[:, 0]) - np.interp(z, LZ, LW) + 0.18) - 0.24, np.abs(Q[:, 1] - np.interp(z, LZ, LH) - np.interp(z, LZ, LY) - 0.10) - 0.24), np.abs(Q[:, 2] - 1.4) - 9.4)
        band = smax(np.abs(barge(Q)) - 0.05, np.maximum(np.abs(Q[:, 1] - 0.30) - 0.20, Q[:, 2] - 6.4), 0.02)
        brow, _ = blade(m, [(3.55, 0.92, 6.6), (2.75, 0.62, 8.3), (1.70, 0.40, 9.7)], [0.30, 0.34, 0.10], [0.14, 0.16, 0.06], Y)
        crown = np.minimum(box(Q, (0, 4.58, -3.75), (1.55, 0.13, 1.35), 0.06), box(Q, (0, 3.62, -3.7), (2.02, 0.12, 1.78), 0.06))
        nac = hoop(m, (5.25, -0.15, -7.2), Z, 1.12, 0.13, 0.22)
        flag = box(Q, (0.75, 7.0, -3.7), (0.85, 0.48, 0.05), 0.03)
        return np.min(np.stack([rail, band, brow, crown, nac, flag]), axis=0)

    def iron(Q):
        m = sym(Q)
        teeth = np.full(len(Q), 1e9)
        for zz in np.arange(6.9, 11.1, 0.52):
            ww = np.interp(zz, LZ, LW) * 0.955
            ll = -0.42 - 0.030 * (zz - 11.0) + 0.05 * max(9.0 - zz, 0) ** 1.4
            gap = min(max((zz - 6.2) * 0.16, 0), 0.42)
            teeth = np.minimum(teeth, cap(m, (ww, ll + gap + 0.04, zz), (ww * 1.0 - 0.02, ll - gap * 0.75, zz + 0.03), 0.20, 0.02))
            teeth = np.minimum(teeth, cap(m, (ww * 0.98, ll - gap - 0.04, zz + 0.26), (ww * 0.98, ll + gap * 0.6, zz + 0.28), 0.18, 0.02))
        return teeth

    def dark(Q):
        m = sym(Q)
        gullet = np.maximum(mouth(Q), barge(Q) + 0.42)
        struts = np.min(np.stack([box(m, (5.0, 0.05, 3.0), (0.72, 0.52, 0.85), 0.18), box(m, (4.9, 0.05, -5.0), (0.60, 0.42, 1.3), 0.15)]), axis=0)
        rings = np.min(np.stack([np.minimum(hoop(m, (3.6, -1.34, z), Y, 0.88, 0.17, 0.24), hoop(m, (3.6, -1.42, z), Y, 0.50, 0.08, 0.16)) for z in (-4.5, 4.5)]), axis=0)
        mast = np.min(np.stack([cap(Q, (1.45, 4.4, -3.7), (1.55, 7.6, -3.7), 0.13, 0.06), cap(Q, (-1.2, 4.4, -3.9), (-1.2, 5.5, -3.9), 0.10), smax(np.abs(ell(Q, (-1.2, 6.0, -3.55), (0.80, 0.62, 0.80))) - 0.045, (Q - V(-1.2, 5.75, -3.7)) @ V(0, 0.80, 0.60), 0.03), cap(Q, (-1.2, 5.55, -3.8), (-1.2, 6.05, -3.35), 0.05)]), axis=0)
        gut = np.min(np.stack([cap(m, (2.2, -1.42, z), (2.2, -1.42, z + 1.6), 0.16) for z in (-6.0, -3.0, 0.2, 2.6)]), axis=0)
        rv = np.min(np.stack([ball(m, (np.interp(zz, LZ, LW) + 0.02, 0.78, zz), 0.085) for zz in np.arange(-7.0, 6.0, 0.86)]), axis=0)
        return np.min(np.stack([gullet, struts, rings, mast, gut, rv]), axis=0)

    def lit(Q):
        m = sym(Q)
        return np.min(np.stack([box(Q, (0, 3.98, -2.72), (1.10, 0.22, 0.08), 0.04), disc(m, (5.25, -0.15, -7.35), Z, 0.76, 0.06, 0.02)] + [box(m, (np.interp(z, LZ, LW) + 0.0, -0.16, z), (0.09, 0.13, 0.32), 0.04) for z in (-4.0, -2.3, -0.6, 1.2, 4.6)]), axis=0)
    b = [piece("plates_hull", hull, 9000, 0.145, 0.45), piece("paint_krell", yellow, 5200, 0.085, 0.35), piece("steel_drill", iron, 2600, 0.060, 0.2), piece("dark_trim", dark, 6000, 0.085, 0.3), piece("glow_vent", lit, 600, 0.075, 0.2), piece("glow_lamp", lambda Q: ell(sym(Q), (2.35, 0.32, 9.05), (0.24, 0.17, 0.36)), 200, 0.06, 0.15)]
    t.add("hull", b)
    t.pair("turret", [el("plates_hull", (0, 0, 0), (0.95, 0.8, 1.05), 26, 16), bx("paint_krell", (0, 0.62, -0.1), (1.1, 0.24, 1.3), 0.45), bx("dark_trim", (0, -0.05, 0.85), (1.3, 0.6, 0.5), 0.45)] + [q for x in (-0.35, 0.35) for q in (cy("metal_frame", (x, -0.1, 0.9), (x, -0.1, 2.6), 0.17, 0.14), cy("dark_trim", (x, -0.1, 2.45), (x, -0.1, 2.75), 0.21, 0.23), cy("glow_vent", (x, -0.1, 2.73), (x, -0.1, 2.77), 0.13, 0.13))])
    t.add("plate", [bx("plates_hull", (0, 0, 0), (2.5, 0.42, 2.5), 0.3, n=8), bx("paint_krell", (0, 0.2, 0), (2.6, 0.14, 2.6), 0.3, n=6), rg("metal_frame", (0, -0.22, 0), (0, 1, 0), 0.62, 0.11, 32), *bolts([(x, -0.22, z) for x in (-0.95, 0.95) for z in (-0.95, 0.95)], 0.12, (1, 0.5, 1))])
    t.done(1.5, {"hull": (0, 0, 0), "turret_r": (5.6, 0.2, 3), "turret_l": (-5.6, 0.2, 3)}, ((0, 1.2, 0.5), 27.0, -36))

if want("receiver"):
    # A strongroom that walks: a vault door for a face, deposit boxes down its flanks, claws to take things with, and six crab's legs
    t = Boss("boss_receiver")
    Y0 = 0.3

    def carapace(Q):
        q = np.abs(np.stack([Q[:, 0] / 3.65, (Q[:, 1] - Y0) / 1.55, (Q[:, 2] - 0.2) / 4.75], axis=1))
        k = (q[:, 0] ** 3.4 + q[:, 1] ** 2.6 + q[:, 2] ** 3.4) ** (1 / 3.4)
        # Four plates, each lapped over the one behind it
        lap = 0.13 * (((Q[:, 2] + 4.6) / 2.35) % 1.0)
        return smax((k - 1.0) * 1.5 - lap, -1.15 - Q[:, 1], 0.12)

    hollow = lambda Q, r=1.6: np.maximum(np.hypot(Q[:, 0], Q[:, 1] + 0.1) - r, 2.6 - Q[:, 2])      # the room behind the door, where the core is
    kept = lambda f, r=1.6: lambda Q: np.maximum(f(Q), -hollow(Q, r))
    shell = kept(carapace, 1.9)

    def lining(Q):
        r = np.hypot(Q[:, 0], Q[:, 1] + 0.1)
        d = np.maximum(np.abs(r - 1.62) - 0.07, np.abs(Q[:, 2] - 3.85) - 1.3)
        back = np.maximum(r - 1.66, np.abs(Q[:, 2] - 2.62) - 0.08)
        k = math.tau / 8
        a = np.arctan2(Q[:, 1] + 0.1, Q[:, 0])
        a = a - np.round(a / k) * k
        ribs = np.maximum(np.maximum(np.abs(r * np.sin(a)) - 0.09, np.abs(r - 1.5) - 0.12), np.abs(Q[:, 2] - 3.85) - 1.25)
        return np.min(np.stack([d, back, ribs]), axis=0)

    def gilt(Q):
        q = Q + V(0, 0.1, 0)
        return np.min(np.stack([hoop(q, (0, 0, z), Z, 1.42, 0.07) for z in (2.95, 3.85, 4.75)]), axis=0)

    def rivets(Q):
        P = sym(Q)
        on = carapace(P)
        out = np.full(len(Q), 9.0)
        for z in (-3.98, -1.62, 0.72, 3.08):
            for a in np.linspace(0.25, 1.3, 7):
                x, y = 3.65 * math.cos(a) ** 0.62, Y0 + 1.55 * math.sin(a) ** 0.75
                out = np.minimum(out, np.linalg.norm(P - V(x, y, z), axis=1) - 0.26)
        return np.maximum(np.maximum(on - 0.07, -on - 0.05), out + 0.16)

    def skirt(Q):
        """A yellow kerb round the foot of the shell."""
        q = (np.abs(Q[:, 0] / 3.78) ** 3.4 + np.abs((Q[:, 2] - 0.2) / 4.9) ** 3.4) ** (1 / 3.4)
        return smax(np.abs(q - 0.985) * 3.4 - 0.13, np.abs(Q[:, 1] + 0.98) - 0.2, 0.05)

    def chevrons(Q):
        q = (np.abs(Q[:, 0] / 3.78) ** 3.4 + np.abs((Q[:, 2] - 0.2) / 4.9) ** 3.4) ** (1 / 3.4)
        band = np.maximum(np.abs(q - 0.985) * 3.4 - 0.16, np.abs(Q[:, 1] + 0.98) - 0.15)
        along = np.where(np.abs(Q[:, 0]) / 3.78 > np.abs(Q[:, 2] - 0.2) / 4.9, Q[:, 2], Q[:, 0])
        return np.maximum(band, np.abs(((along + Q[:, 1]) / 0.72) % 1.0 - 0.5) * 0.72 - 0.17)

    def under(Q):
        """The keel: hip blocks, and the grate its furnace breathes through."""
        P = sym(Q)
        d = box(P, (0, -1.15, 0.2), (2.7, 0.35, 4.0), 0.2)
        for z in (3.4, 1.6, -2.9):
            d = np.minimum(d, np.minimum(cap(P, (1.6, -0.95, z), (3.5, -0.6, z), 0.5, 0.56), disc(P, (3.55, -0.6, z), X, 0.68, 0.24, 0.06)))
        for a in np.arange(4) * math.tau / 4 + math.tau / 8:
            c, n = math.cos(a), math.sin(a)
            d = np.minimum(d, chain(Q, [(1.8 * c, -1.3, -0.6 + 1.8 * n), (1.8 * c, -1.85, -0.6 + 1.8 * n), (1.25 * c, -2.3, -0.6 + 1.25 * n)], [0.2, 0.17, 0.05], 0.05))
        return np.minimum(d, hoop(Q, (0, -1.62, -0.6), Y, 1.8, 0.13))

    def boxes(Q):
        """The front of every deposit box, in rows between the legs."""
        P = sym(Q)
        z = P[:, 2] - 0.25
        gz, gy = (z / 0.62) - np.round(z / 0.62), np.round((P[:, 1] - 0.12) / 0.5)
        y = P[:, 1] - 0.12 - gy * 0.5
        face = np.maximum(np.maximum(np.abs(gz) * 0.62 - 0.265, np.abs(y) - 0.2), np.abs(P[:, 0] - 3.8) - 0.09)
        return np.maximum(np.maximum(face, np.abs(z) - 2.75), np.abs(P[:, 1] - 0.12) - 0.72)

    def pulls(Q):
        P = sym(Q)
        z = P[:, 2] - 0.25
        gz = z - np.round(z / 0.62) * 0.62
        y = P[:, 1] - 0.12 - np.round((P[:, 1] - 0.12) / 0.5) * 0.5
        q = np.stack([P[:, 0] - 3.93, y + 0.03, gz], axis=1)
        d = np.minimum(hoop(q, (0, 0, 0), X, 0.075, 0.026), box(q, (-0.02, 0.12, 0), (0.025, 0.04, 0.12), 0.01))
        return np.maximum(np.maximum(d, np.abs(z) - 2.75), np.abs(P[:, 1] - 0.12) - 0.72)

    def rack(Q):
        P = sym(Q)
        return np.minimum(box(P, (3.35, 0.12, 0.25), (0.42, 0.86, 2.95), 0.08), disc(Q, (0, -0.1, 4.55), Z, 1.98, 0.55, 0.06))

    def door(Q):
        C = (0, -0.1, 5.2)
        d = disc(Q, C, Z, 1.62, 0.3, 0.07)
        r = np.hypot(Q[:, 0], Q[:, 1] + 0.1)
        for at in (1.38, 0.62):
            d = groove(d, r - at, 0.05, 0.07)
        hinge = np.min(np.stack([cap(Q, (-1.75, y - 0.18, 5.15), (-1.75, y + 0.18, 5.15), 0.2) for y in (-0.75, 0.55)] + [box(Q, (-1.4, y, 5.3), (0.45, 0.13, 0.14), 0.04) for y in (-0.75, 0.55)]), axis=0)
        return np.minimum(d, hinge)

    def frame_(Q):
        return np.maximum(np.abs(np.hypot(Q[:, 0], Q[:, 1] + 0.1) - 1.86) - 0.17, np.abs(Q[:, 2] - 4.98) - 0.24)

    def lock(Q):
        """Bolts all round the door and the big wheel in the middle."""
        q = Q + V(0, 0.1, 0)
        k = math.tau / 12
        a = np.arctan2(q[:, 1], q[:, 0])
        a = a - np.round(a / k) * k
        r = np.hypot(q[:, 0], q[:, 1])
        f = np.stack([r * np.cos(a), r * np.sin(a), q[:, 2]], axis=1)
        d = np.minimum(cap(f, (1.12, 0, 5.5), (1.66, 0, 5.5), 0.1), ball(f, (1.86, 0, 5.24), 0.09))
        k5 = math.tau / 5
        a5 = np.arctan2(q[:, 1], q[:, 0]) - math.tau / 4
        a5 = a5 - np.round(a5 / k5) * k5
        g5 = np.stack([r * np.cos(a5), r * np.sin(a5), q[:, 2]], axis=1)
        wheel = np.minimum(hoop(q, (0, 0, 5.85), Z, 0.82, 0.085), np.minimum(cap(g5, (0, 0, 5.8), (1.08, 0, 5.85), 0.07), ball(g5, (1.1, 0, 5.85), 0.12)))
        return np.min(np.stack([d, wheel, cap(q, (0, 0, 5.4), (0, 0, 5.98), 0.2, 0.16)]), axis=0)

    span((-4.6, -3.6, -5.4), (4.6, 2.6, 6.6))
    b = [piece("plates_hull", shell, 12000, 0.07, 0.2), piece("metal_frame", lining, 4200, 0.05, 0.13), piece("brass_trim", gilt, 1800, 0.04, 0.12), piece("metal_frame", frame_, 2200, 0.05, 0.15), piece("metal_frame", rivets, 5200, 0.04, 0.13), piece("paint_krell", kept(skirt), 4200, 0.055, 0.16), piece("dark_trim", kept(chevrons), 4200, 0.045, 0.14), piece("metal_frame", kept(under), 9000, 0.06, 0.18),
         piece("dark_trim", kept(rack), 3000, 0.06, 0.18), piece("plates_hull", boxes, 6000, 0.04, 0.13), piece("brass_trim", pulls, 7000, 0.022, 0.08),
         cy("glow_vent", (0, -1.62, -0.6), (0, -1.46, -0.6), 1.5, 1.5, 32),
         cy("dark_trim", (0, 1.6, -3.4), (0, 2.9, -3.8), 0.42, 0.34), rg("metal_frame", (0, 2.9, -3.8), (0, 1, -0.3), 0.34, 0.08, 28), cy("dark_trim", (0, 1.6, 3.0), (0, 2.2, 3.0), 0.75, 0.6, 28), rg("metal_frame", (0, 2.0, 3.0), (0, 1, 0), 0.72, 0.09, 32)]
    for s in (1, -1):
        b += [el("glow_lamp", (2.55 * s, 0.55, 4.72), (0.32, 0.28, 0.2), 18, 10), rg("metal_frame", (2.55 * s, 0.55, 4.7), (0.25 * s, 0.1, 1), 0.33, 0.07, 26, 6), tb("rubber_hose", [(1.0 * s, 1.75, -2.6), (2.0 * s, 2.3, -3.5), (2.6 * s, 1.2, -3.9)], [0.13] * 3, 10), bx("glow_vent", (1.1 * s, 0.5, -4.52), (1.1, 0.5, 0.12), 0.4, n=4)]
    t.add("hull", b)
    # The door turns on its hinge, so it is modelled about it
    hinge_ = V(-1.75, -0.1, 5.2)
    span((-0.9, -2.4, -0.9), (4.2, 2.4, 1.2))
    t.add("door", [piece("metal_frame", lambda Q: door(Q + hinge_), 7000, 0.045, 0.15), piece("brass_trim", lambda Q: lock(Q + hinge_), 7000, 0.035, 0.12)])
    t.add("head", [hl(lambda x, y, z: "paint_krell" if y > 0.55 else "plates_hull", [(-1.3, (0, 1.0, 0.6)), (-0.8, (0, 1.45, 0.82)), (0.6, (0, 1.5, 0.82)), (1.15, (-0.05, 1.3, 0.65))], 4.5, 0.2, 36), bx("dark_trim", (0, 0.1, 1.12), (2.5, 0.68, 0.2), 0.4), cy("metal_frame", (0.9, 0.7, -0.5), (0.95, 1.9, -0.7), 0.06, 0.03), el("glow_red", (0.95, 1.95, -0.7), (0.09, 0.09, 0.09), 10, 8)] + [bx("metal_frame", (1.5 * s, 0.05, 0.1), (0.3, 0.7, 0.9), 0.5) for s in (1, -1)])
    t.pair("pod", [bx("plates_hull", (0, 0, 0), (1.9, 1.35, 2.7), 0.3, n=8), bx("paint_krell", (0, 0.05, -1.3), (1.7, 1.0, 0.2), 0.35), bx("dark_trim", (0, 0.66, 0), (1.6, 0.16, 2.3), 0.3)] + [q for k in range(4) for q in (rg("metal_frame", (-0.45 + (k % 2) * 0.9, 0.76, -0.6 + (k // 2) * 1.2), (0, 1, 0), 0.25, 0.06, 22, 6), tb("paint_red", [(-0.45 + (k % 2) * 0.9, 0.62, -0.6 + (k // 2) * 1.2), (-0.45 + (k % 2) * 0.9, 0.78, -0.6 + (k // 2) * 1.2), (-0.45 + (k % 2) * 0.9, 0.98, -0.6 + (k // 2) * 1.2)], [0.18, 0.18, 0.01], 14))])

    # The claws: an arm with its lower jaw, and the jaw that snaps
    def arm(Q):
        return np.min(np.stack([ball(Q, (0, 0, 0), 0.62), cap(Q, (0, 0, 0), (0.95, 0.25, 1.25), 0.4, 0.44), disc(Q, (0.95, 0.25, 1.25), Y, 0.56, 0.5, 0.06), cap(Q, (0.95, 0.25, 1.25), (0.6, -0.1, 2.3), 0.4, 0.5)]), axis=0)

    def palm(Q):
        d = smin(ell(Q, (0.55, -0.2, 2.95), (0.72, 0.62, 0.95)), chain(Q, [(0.8, -0.25, 3.4), (1.0, -0.4, 4.2), (0.62, -0.5, 5.1), (0.08, -0.52, 5.55)], [0.5, 0.42, 0.28, 0.05], 0.05), 0.12)
        return groove(d, np.abs(Q[:, 1] + 0.3), 0.05, 0.05)

    def teeth_(pts, side):
        return lambda Q: np.min(np.stack([cap(Q, p, (p[0] + side * 0.3, p[1], p[2] + 0.02), 0.13, 0.03) for p in pts]), axis=0)

    def arm_steel(Q):
        return np.minimum(np.minimum(cap(Q, (0.35, 0.55, 0.5), (0.7, 0.62, 1.9), 0.13), cap(Q, (0.7, 0.62, 1.9), (0.62, 0.3, 2.7), 0.08)), np.minimum(disc(Q, (0.95, 0.75, 1.25), Y, 0.3, 0.09, 0.03), disc(Q, (0.1, 0.3, 3.05), Y, 0.33, 0.16, 0.04)))
    span((-1.6, -1.6, -1.0), (2.2, 1.6, 6.2))
    t.pair("arm", [piece("plates_hull", arm, 4200, 0.05, 0.15), piece("paint_krell", palm, 5200, 0.045, 0.14), piece("metal_frame", arm_steel, 1800, 0.035, 0.11), piece("bone_tooth", teeth_([(0.72, -0.4, 3.95), (0.62, -0.44, 4.4), (0.36, -0.48, 4.85)], -1), 900, 0.03, 0.1)])

    def jaw(Q):
        return groove(chain(Q, [(0, 0, 0), (-0.42, -0.05, 0.8), (-0.42, -0.15, 1.6), (0.0, -0.22, 2.3)], [0.42, 0.36, 0.24, 0.05], 0.05), np.abs(Q[:, 1] + 0.05), 0.05, 0.05)
    span((-1.2, -0.9, -0.8), (1.0, 0.8, 2.8))
    t.pair("jaw", [piece("paint_krell", jaw, 3200, 0.04, 0.13), piece("metal_frame", lambda Q: disc(Q, (0, 0, 0), Y, 0.26, 0.5, 0.04), 700, 0.035, 0.11), piece("bone_tooth", teeth_([(-0.2, -0.08, 0.95), (-0.24, -0.12, 1.4), (-0.1, -0.18, 1.85)], 1), 900, 0.03, 0.1)])

    # A leg hangs straight down from its hip, its outer side towards -Z: the game bends it.  Thigh 3.6 long, shin 7.0, ankle 0.4 above the sole
    def crab_thigh(Q):
        y = -Q[:, 1]
        r = np.interp(y, [-0.2, 0.4, 1.4, 2.6, 3.3], [0.5, 0.62, 0.66, 0.5, 0.42])
        d = np.sqrt((Q[:, 0] / 0.86) ** 2 + (Q[:, 2] + 0.05) ** 2) - r + 0.05 * np.clip(np.cos((y - 0.2) * math.tau / 1.05), 0, 1) ** 8
        ridge = np.maximum(np.maximum(np.abs(Q[:, 0]) - 0.12, -Q[:, 2] - r - 0.2), np.maximum(0.35 - y, y - 2.9))
        return smax(np.minimum(d, np.maximum(ridge, Q[:, 2])), np.maximum(0.05 - y, y - 3.25), 0.06)

    def crab_knee(Q):
        ram = np.minimum(cap(Q, (0, -0.6, 0.72), (0, -2.0, 0.66), 0.14), cap(Q, (0, -2.0, 0.66), (0, -3.3, 0.36), 0.08))
        return np.min(np.stack([ram, disc(Q, (0, -3.6, 0), X, 0.52, 0.5, 0.06), cap(Q, (0, -3.0, 0), (0, -3.6, 0), 0.34), disc(Q, (0, 0, 0), X, 0.5, 0.62, 0.06), cap(Q, (0, 0, 0), (0, -0.4, 0), 0.4)]), axis=0)

    def crab_marks(Q):
        y = -Q[:, 1]
        r = np.interp(y, [2.6, 3.3], [0.5, 0.42])
        band = np.maximum(np.abs(np.sqrt((Q[:, 0] / 0.86) ** 2 + (Q[:, 2] + 0.05) ** 2) - r) - 0.05, np.abs(y - 2.95) - 0.17)
        return np.minimum(band, np.minimum(disc(sym(Q), (0.52, -3.6, 0), X, 0.3, 0.07, 0.03), disc(sym(Q), (0.64, 0, 0), X, 0.3, 0.07, 0.03)))
    span((-1.2, -4.6, -1.3), (1.2, 0.9, 1.3))
    t.add("thigh_r", [piece("plates_hull", crab_thigh, 3600, 0.045, 0.14), piece("metal_frame", crab_knee, 3000, 0.04, 0.13), piece("paint_krell", crab_marks, 1500, 0.034, 0.11)])

    bow = lambda y: -0.55 * np.sin(np.clip(y / 7.0, 0, 1) * math.pi) ** 0.9

    def crab_shin(Q):
        y = -Q[:, 1]
        r = np.interp(y, [-0.35, 0.5, 1.5, 3.4, 5.4, 6.9], [0.36, 0.6, 0.66, 0.5, 0.33, 0.2])
        d = np.sqrt((Q[:, 0] / 0.8) ** 2 + (Q[:, 2] - bow(y)) ** 2) - r
        for at in (2.35, 4.1, 5.6):
            d = groove(d, y - at, 0.07, 0.09)
        ridge = np.maximum(np.abs(Q[:, 0]) - 0.1, np.maximum(bow(y) - Q[:, 2] - r - 0.16, np.maximum(0.6 - y, y - 5.4)))
        return smax(np.minimum(d, np.maximum(ridge, Q[:, 2] - bow(y))) * 0.8, np.maximum(-0.35 - y, y - 6.95), 0.05)

    def crab_shin_marks(Q):
        y = -Q[:, 1]
        r = np.interp(y, [0.5, 1.5, 3.4], [0.6, 0.66, 0.5])
        q = np.sqrt((Q[:, 0] / 0.8) ** 2 + (Q[:, 2] - bow(y)) ** 2) - r
        spur = chain(Q, [(0, 0.05, -0.3), (0, 0.5, -0.62), (0, 1.05, -0.72)], [0.34, 0.24, 0.03], 0.05)
        return np.minimum(np.minimum(spur, np.maximum(np.abs(q) - 0.05, np.abs(y - 1.75) - 0.24)), np.maximum(np.abs(q) - 0.05, np.abs(y - 3.0) - 0.08))
    span((-1.1, -7.6, -1.7), (1.1, 1.4, 1.1))
    t.add("shin_r", [piece("plates_hull", crab_shin, 4600, 0.045, 0.14), piece("paint_krell", crab_shin_marks, 2200, 0.036, 0.12)])

    def hoof(Q):
        r = np.hypot(Q[:, 0], Q[:, 2])
        d = smax(r - np.interp(-Q[:, 1], [-0.25, 0.1, 0.3, 0.4], [0.24, 0.34, 0.56, 0.6]), np.maximum(-Q[:, 1] - 0.4, Q[:, 1] - 0.25), 0.04)
        k = math.tau / 5
        a = np.arctan2(Q[:, 0], Q[:, 2])
        a = a - np.round(a / k) * k
        f = np.stack([r * np.sin(a), Q[:, 1], r * np.cos(a)], axis=1)
        return np.minimum(d, np.maximum(chain(f, [(0, -0.1, 0.35), (0, -0.2, 0.75), (0, -0.4, 1.05)], [0.18, 0.14, 0.03], 0.04), -0.4 - Q[:, 1]))
    span((-1.4, -0.7, -1.4), (1.4, 0.6, 1.4))
    t.add("foot_r", [piece("metal_frame", hoof, 1800, 0.034, 0.11)])
    t.pair("port", [bx("dark_trim", (-0.35, 0, 0), (0.8, 1.5, 1.5), 0.35, n=7), cy("plates_hull", (-1.8, 0, 0), (-0.6, 0, 0), 0.55, 0.65, 24), rg("paint_krell", (0.0, 0, 0), (1, 0, 0), 0.72, 0.1, 36), *bolts([(0.05, y, z) for y in (-0.6, 0.6) for z in (-0.6, 0.6)], 0.09, (0.5, 1, 1))])
    pl = {"hull": (0, 8, 0), "head": (0, 10.75, 3), "door": (-1.75, 7.9, 5.2), "pod_r": (2.6, 10, -1.8), "pod_l": (-2.6, 10, -1.8), "arm_r": (2.9, 7.3, 4.4), "arm_l": (-2.9, 7.3, 4.4), "jaw_r": (3.0, 7.3, 7.45), "jaw_l": (-3.0, 7.3, 7.45), "thigh_r": (7.4, 8.0, 0), "shin_r": (9.2, 8.0, 0), "foot_r": (9.2, 1.0, 0), "port_r": (6.6, 6.4, -0.5)}
    t.done(1.5, pl, ((0, 5.8, 1), 31.0, -32))

if want("thunderhead"):
    t = Boss("boss_thunderhead")
    span((-7.6, -3.2, -7.6), (7.6, 4.2, 7.6))

    def pol(Q):
        return np.hypot(Q[:, 0], Q[:, 2]), np.arctan2(Q[:, 2], Q[:, 0])

    def dish(Q):
        r, a = pol(Q)
        top = np.interp(r, [1.7, 2.4, 4.2, 5.5, 6.4, 6.9], [0.80, 0.98, 0.98, 0.74, 0.26, -0.2])
        low = np.interp(r, [0.0, 3.9, 4.5, 5.3, 6.2, 6.9], [-2.05, -2.05, -1.95, -1.45, -0.62, -0.2])
        return smax((Q[:, 1] - top) * 0.85, (low - Q[:, 1]) * 0.72, 0.18)

    def hull(Q):
        r, a = pol(Q)
        d = smax(dish(Q), 1.75 - r, 0.10)
        d = groove(groove(d, r - 3.2, 0.05, 0.08), r - 5.05, 0.05, 0.08)
        d = groove(d, np.where((r > 3.2) & (Q[:, 1] > -0.4), np.abs(((a / math.tau * 16) % 1.0) - 0.5) * math.tau / 16 * r * -1 + math.tau / 32 * r, 9.0), 0.045, 0.07)
        blis = np.min(np.stack([ell(Q, (math.cos(k) * 5.55, 0.40, math.sin(k) * 5.55), (0.62, 0.42, 0.62)) for k in np.arange(4) * math.pi / 2 + 0.785]), axis=0)
        return smin(d, blis, 0.25)

    def red(Q):
        r, a = pol(Q)
        rim = smax(np.hypot(r - 6.35, (Q[:, 1] + 0.10) * 1.15) - 0.46, -9 - r, 0.02)
        rim = groove(rim, np.abs(((a / math.tau * 24) % 1.0) - 0.5) * math.tau / 24 * r * -1 + math.tau / 48 * r, 0.05, 0.08)
        k = np.abs(((a / math.tau * 8 + 0.5) % 1.0) - 0.5) * math.tau / 8 * r
        ribs = np.maximum(np.maximum(k - 0.24, np.abs(dish(Q) - 0.07) - 0.12), np.maximum(3.35 - r, np.maximum(r - 5.9, -Q[:, 1])))
        flag = box(Q, (-0.75, 2.75, -4.75), (0.55, 0.32, 0.045), 0.03)
        fin = np.min(np.stack([blade(Q, [(math.cos(q) * 6.5, 0.1, math.sin(q) * 6.5), (math.cos(q) * 7.1, 0.75, math.sin(q) * 7.1), (math.cos(q) * 7.3, 1.7, math.sin(q) * 7.3)], [0.55, 0.42, 0.05], [0.10, 0.08, 0.03], (-math.sin(q), 0, math.cos(q)))[0] for q in np.arange(4) * math.pi / 2]), axis=0)
        return np.min(np.stack([rim, ribs, flag, fin]), axis=0)

    def iron(Q):
        r, a = pol(Q)
        belly = np.min(np.stack([hoop(Q, (0, -2.05, 0), Y, 3.95, 0.20, 0.26), hoop(Q, (0, -1.35, 0), Y, 5.45, 0.11, 0.16), hoop(Q, (0, 0.60, 0), Y, 1.92, 0.18, 0.26)]), axis=0)
        k = ((a / math.tau * 12) % 1.0 - 0.5) * math.tau / 12 * np.maximum(r, 1.0)
        slats = np.maximum(np.maximum(np.abs(k) - 0.55, np.abs(dish(Q)) - 0.09), np.maximum(np.maximum(4.35 - r, r - 5.2), Q[:, 1] + 0.7)) + 0.05 * np.sign(np.sin(r * 26))
        mast = np.minimum(cap(Q, (-1.2, 0.8, -4.3), (-1.32, 3.15, -4.8), 0.09, 0.04), box(Q, (0, 1.08, 4.95), (0.62, 0.22, 0.22), 0.08))
        rv = np.maximum(np.sqrt((((a / math.tau * 40) % 1.0 - 0.5) * math.tau / 40 * r) ** 2 + (r - 4.72) ** 2 + (Q[:, 1] - 0.93) ** 2) - 0.085, -Q[:, 1])
        return np.min(np.stack([belly, slats, mast, rv]), axis=0)

    def brass(Q):
        r, a = pol(Q)
        big = np.sqrt((r - 2.2) ** 2 + ((Q[:, 1] - 0.92) / 1.1) ** 2) - 0.27
        spikes = np.min(np.stack([cap(Q, (math.cos(q) * 2.25, 1.10, math.sin(q) * 2.25), (math.cos(q) * 2.40, 1.55, math.sin(q) * 2.40), 0.10, 0.02) for q in np.linspace(0, math.tau, 17)[:-1] if abs(math.cos(q)) > 0.3 or math.sin(q) < 0]), axis=0)
        return np.min(np.stack([big, spikes, hoop(Q, (0, 0.98, 4.2), Y, 1.55, 0.14, 0.18), hoop(Q, (0, -0.72, 0), Y, 6.02, 0.09, 0.12)]), axis=0)
    b = [piece("plates_hull", hull, 6500, 0.115, 0.4), piece("paint_syndicate", red, 5600, 0.085, 0.3), piece("metal_frame", iron, 4200, 0.075, 0.25), piece("brass_trim", brass, 3000, 0.062, 0.25), bx("leather_seat", (0, 1.15, 3.8), (0.8, 1.1, 0.3), 0.5, (-8, 0, 0)),
         piece("glow_blue", lambda Q: np.min(np.stack([ell(Q, (math.cos(q) * 6.78, -0.08, math.sin(q) * 6.78), (0.13, 0.13, 0.13)) for q in np.linspace(0, math.tau, 25)[:-1] + 0.13] + [hoop(Q, (0, -2.12, 0), Y, 3.4, 0.09)]), axis=0), 900, 0.055, 0.15)]
    t.add("hull", b)
    t.add("coil", [cy("brass_trim", (0, -0.4, 0), (0, 2.6, 0), 0.46, 0.26, 24), el("plates_hull", (0, -0.35, 0), (0.75, 0.5, 0.75), 24, 12)] + [rg("dark_trim", (0, 0.35 + j * 0.5, 0), (0, 1, 0), 0.62 - j * 0.06, 0.12, 36, 8) for j in range(5)] + [rg("brass_trim", (0, 2.5, 0), (0, 1, 0), 0.3, 0.09, 28, 8)] + [tb("brass_trim", [(math.cos(a) * 0.3, 2.45, math.sin(a) * 0.3), (math.cos(a) * 0.62, 2.85, math.sin(a) * 0.62), (math.cos(a) * 0.4, 3.35, math.sin(a) * 0.4)], [0.07, 0.06, 0.01], 7) for a in (0, 2.09, 4.19)])
    t.add("arm", [tb("plates_hull", [(-2.6, 0, 0), (-1.2, 0.05, 0), (0, -0.2, 0)], [0.55, 0.42, 0.5], 16, 0.8)])
    ro = [cy("metal_frame", (0, -0.25, 0), (0, 0.35, 0), 0.75, 0.9, 28), el("brass_trim", (0, -0.35, 0), (0.6, 0.35, 0.6), 22, 10)]
    for k in range(8):
        a = k * math.pi / 4
        ro.append(bx("steel_drill", (math.cos(a) * 2.1, 0, math.sin(a) * 2.1), (3.0, 0.09, 0.85), 0.5, (24, -math.degrees(a), 0), 6))
    t.add("rotor", ro)
    pl = {"hull": (0, 0, 0), "rotor": (0, -2.2, 0), "coil": (4.5, 0.2, 4.5)}
    t.done(1.2, pl, ((0, 0.3, 0), 20.0, -30))
