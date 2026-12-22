"""Builds everything met in space: raiders, drones, freighters, the lane spire, stations, wrecks and asteroids (assets/models/space/*.glb).
Ships face +Z in Godot space. Run:  python space.py <out_dir> [preview_dir] [name ...]
"""
import sys, os, math, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from common import *  # noqa: E402,F403
from mathutils import noise  # noqa: E402

OUT, PREV, ONLY = sys.argv[1], (sys.argv[2] if len(sys.argv) > 2 else ""), sys.argv[3:]
os.makedirs(OUT, exist_ok=True)
reset()
paint(hull_main=((0.82, 0.62, 0.16), 0.42, 0.25), hull_dark=((0.2, 0.21, 0.25), 0.45, 0.5), plates_steel=((0.42, 0.44, 0.5), 0.4, 0.6), dark_trim=((0.07, 0.07, 0.09), 0.5, 0.3), paint_mark=((0.8, 0.18, 0.14), 0.42, 0.15), brass_band=((0.84, 0.62, 0.28), 0.3, 0.9),
      steel_gun=((0.6, 0.62, 0.68), 0.3, 0.9), glow_eye=((1.0, 0.35, 0.2), 0.2, 0, 4.0), glow_engine=((1.0, 0.55, 0.25), 0.2, 0, 5.0), glow_window=((1.0, 0.85, 0.6), 0.2, 0, 2.0), glow_cool=((0.45, 0.9, 1.0), 0.2, 0, 3.0), glass_canopy=((0.3, 0.55, 0.75, ), 0.05, 0.3),
      hull_white=((0.9, 0.9, 0.88), 0.4, 0.2), hull_orange=((0.95, 0.5, 0.15), 0.42, 0.2), masonry_old=((0.62, 0.6, 0.66), 0.8, 0.1), glyph_old=((0.52, 0.5, 0.6), 0.6, 0.2), rust_old=((0.45, 0.3, 0.22), 0.85, 0.3), rock_grey=((0.5, 0.46, 0.43), 0.95, 0), ice_core=((0.65, 0.85, 1.0), 0.2, 0), solar_panel=((0.12, 0.2, 0.42), 0.25, 0.3), canvas_card=((0.76, 0.55, 0.33), 0.9, 0))
R = random.Random(11)


def thing(name, parts, view, dist=0.5, samples=18):
    """parts: {name: (pivot, pieces, parent)} or a plain list of pieces."""
    if ONLY and name not in ONLY:
        return
    t = Thing(name)
    if isinstance(parts, list):
        parts = {"body": ((0, 0, 0), parts, None)}
    for k, (pv, ps, par) in parts.items():
        t.part(k, pv, ps, par)
    t.save(OUT, PREV, samples=samples, distance=dist, view=view)


def wing(mat, pts, thick):
    """A flat plate through Godot points (convex, in order), thickened along its normal and thinned at the edge."""
    P_ = [G(*q) for q in pts]
    n = (P_[1] - P_[0]).cross(P_[2] - P_[0]).normalized()
    c = sum(P_, Vector()) / len(P_)
    k = len(P_)
    inner = [c + (q - c) * 0.88 for q in P_]
    v = [q + n * thick * 0.18 for q in P_] + [q - n * thick * 0.18 for q in P_] + [q + n * thick * 0.5 for q in inner] + [q - n * thick * 0.5 for q in inner]
    f = [tuple(range(2 * k, 3 * k)), tuple(reversed(range(3 * k, 4 * k)))]
    for i in range(k):
        j = (i + 1) % k
        f += [(i, j, 2 * k + j, 2 * k + i), (k + j, k + i, 3 * k + i, 3 * k + j), (i, k + i, k + j, j)]
    return v, f, mat


def sym(ps):
    return ps + mirror_x(ps)


def spun(ps, n, axis="z"):
    out = []
    for k in range(n):
        a = k * math.tau / n
        c, s = math.cos(a), math.sin(a)
        for v, f, m in ps:
            out.append(([Vector((q.x * c - q.z * s, q.y, q.x * s + q.z * c)) if axis == "z" else Vector((q.x * c - q.y * s, q.x * s + q.y * c, q.z)) for q in v], f, m))
    return out


# ------------------------------------------------------------ raiders
# the dart: a hooked, forward-swept interceptor
b = [tb("hull_dark", [(0, 0, -2.2), (0, 0.05, -1.4), (0, 0.08, 0), (0, 0.0, 1.6), (0, -0.08, 2.9)], [0.42, 0.62, 0.66, 0.42, 0.08], 18, 0.72), tb("hull_main", [(0, 0.24, -1.9), (0, 0.36, -0.9), (0, 0.32, 0.3), (0, 0.16, 1.5)], [0.26, 0.42, 0.4, 0.12], 16, 0.6), el("glass_canopy", (0, 0.42, 0.75), (0.26, 0.2, 0.62), 18, 12), rg("dark_trim", (0, 0.36, 0.75), (0, 1, 0), 0.4, 0.05, 24, 6, 1.0)]
b += sym([wing("hull_main", [(0.45, 0.0, 0.6), (0.45, 0.0, -1.5), (2.5, 0.3, -0.7), (3.0, 0.36, 0.7), (2.6, 0.3, 0.9)], 0.24), wing("hull_dark", [(0.5, 0.08, 0.2), (0.5, 0.08, -1.1), (1.7, 0.28, -0.6), (1.9, 0.3, 0.15)], 0.2), wing("paint_mark", [(1.9, 0.27, -0.55), (2.25, 0.32, -0.5), (2.5, 0.35, 0.45), (2.15, 0.31, 0.4)], 0.27),
          tb("steel_gun", [(2.6, 0.3, 0.1), (2.62, 0.3, 1.2), (2.62, 0.3, 2.3)], [0.12, 0.08, 0.05], 10), wing("hull_dark", [(0.35, 0.3, -1.2), (0.35, 0.3, -2.1), (0.95, 1.25, -2.5), (0.95, 1.25, -2.0)], 0.14), cy("dark_trim", (0.52, 0.05, -1.3), (0.52, 0.05, -2.4), 0.32, 0.38, 20), cy("glow_engine", (0.52, 0.05, -2.36), (0.52, 0.05, -2.46), 0.3, 0.26, 20), rg("steel_gun", (0.52, 0.05, -2.4), (0, 0, 1), 0.36, 0.04, 22, 6), bx("glow_eye", (0.24, -0.02, 2.2), (0.2, 0.05, 0.3), 0.4, (0, -8, 12))])
thing("dart", b, ((0, 0.2, 0), 9.5, -140))

# the lancer: a heavy gun with an engine attached
b = [bx("hull_dark", (0, 0, -0.6), (1.7, 1.3, 4.2), 0.3, n=8), bx("hull_main", (0, 0.5, -0.8), (1.3, 0.7, 3.2), 0.35, n=8), bx("plates_steel", (0, -0.55, 0.0), (1.2, 0.5, 3.4), 0.3), tb("steel_gun", [(0, -0.62, 1.2), (0, -0.62, 2.6), (0, -0.62, 4.3)], [0.3, 0.2, 0.17], 16), rg("dark_trim", (0, -0.62, 3.2), (0, 0, 1), 0.2, 0.06), rg("dark_trim", (0, -0.62, 4.2), (0, 0, 1), 0.2, 0.07), el("glass_canopy", (0, 0.66, 1.15), (0.36, 0.28, 0.62), 18, 12), bx("dark_trim", (0, 0.86, -1.4), (0.5, 0.3, 1.2), 0.4)]
b += sym([wing("hull_dark", [(0.8, 0.1, 0.9), (0.8, 0.1, -1.9), (2.6, -0.35, -2.1), (3.1, -0.45, -0.6)], 0.34), wing("paint_mark", [(1.7, -0.05, 0.4), (1.7, -0.05, -1.9), (2.0, -0.12, -1.95), (2.05, -0.12, 0.2)], 0.4), bx("hull_main", (3.0, -0.45, -1.2), (0.5, 0.6, 2.6), 0.35), cy("dark_trim", (3.0, -0.45, 0.1), (3.0, -0.45, 0.75), 0.2, 0.15, 14)] +
         [cy("glow_eye", (3.0 + 0.09 * i, -0.45 + 0.09 * j, 0.74), (3.0 + 0.09 * i, -0.45 + 0.09 * j, 0.78), 0.045, n=8) for i in (-1, 1) for j in (-1, 1)] + [cy("dark_trim", (0.5, 0.05, -2.5), (0.5, 0.05, -3.2), 0.4, 0.46, 20), cy("glow_engine", (0.5, 0.05, -3.16), (0.5, 0.05, -3.26), 0.38, 0.32, 20), rg("steel_gun", (0.5, 0.05, -3.2), (0, 0, 1), 0.44, 0.05, 24, 6), wing("hull_main", [(0.6, 0.6, -1.4), (0.6, 0.6, -2.6), (0.8, 1.8, -3.0), (0.8, 1.8, -2.4)], 0.18), bx("glow_eye", (0.45, 0.28, 1.52), (0.24, 0.07, 0.06), 0.4)])
thing("lancer", b, ((0, 0, 0), 12, -140))

# the wasp: a swarm drone, one eye and three claws
b = [el("hull_dark", (0, 0, 0), (0.42, 0.42, 0.5), 20, 14), rg("hull_main", (0, 0, 0.05), (0, 0, 1), 0.46, 0.1, 28, 8), el("glow_eye", (0, 0, 0.42), (0.2, 0.2, 0.14), 16, 10), cy("dark_trim", (0, 0, -0.4), (0, 0, -0.75), 0.22, 0.28, 16), cy("glow_engine", (0, 0, -0.72), (0, 0, -0.79), 0.22, 0.18, 16)]
b += spun([wing("hull_main", [(0.4, 0.0, 0.2), (0.4, 0.0, -0.4), (1.15, 0.0, -0.75), (1.3, 0.0, 0.1), (1.1, 0.0, 0.75)], 0.12), cy("steel_gun", (1.12, 0, 0.5), (1.02, 0, 1.15), 0.045, 0.02, 8)], 3, "z")
thing("wasp", b, ((0, 0, 0), 5, -140), 0.3)

# the ace's ship: long, black and red, with four blades
b = [tb("dark_trim", [(0, 0, -3.0), (0, 0.05, -1.6), (0, 0.06, 0.5), (0, 0, 2.6), (0, -0.05, 4.4)], [0.5, 0.72, 0.62, 0.32, 0.04], 20, 0.8), tb("paint_mark", [(0, 0.3, -2.6), (0, 0.46, -1.2), (0, 0.38, 0.4), (0, 0.18, 2.4)], [0.2, 0.36, 0.32, 0.06], 14, 0.6), el("glass_canopy", (0, 0.44, 0.9), (0.24, 0.2, 0.7), 18, 12), cy("hull_dark", (0, 0, -2.7), (0, 0, -3.5), 0.6, 0.66, 26), cy("glow_eye", (0, 0, -3.46), (0, 0, -3.58), 0.56, 0.48, 26), rg("brass_band", (0, 0, -3.5), (0, 0, 1), 0.64, 0.05, 32, 6)]
b += spun([wing("dark_trim", [(0, 0.45, 1.2), (0, 0.45, -1.7), (0, 3.6, -3.4), (0, 4.5, -2.9), (0, 3.2, -0.8)], 0.26), wing("paint_mark", [(0, 1.5, 0.05), (0, 1.5, -2.2), (0, 1.95, -2.4), (0, 2.0, -0.2)], 0.3), tb("steel_gun", [(0, 2.5, -1.2), (0, 2.52, 0.6), (0, 2.52, 1.8)], [0.14, 0.1, 0.05], 10), cy("glow_eye", (0, 2.52, 1.76), (0, 2.52, 1.86), 0.06, n=8)], 3, "z")
b += sym([bx("glow_eye", (0.2, 0.0, 3.0), (0.14, 0.04, 0.7), 0.4, (0, -5, 0))])
thing("ace", b, ((0, 0, 0), 13, -140))

# the skiff: Syndicate, all sail and lightning
b = [tb("hull_dark", [(0, -0.2, -2.0), (0, -0.25, -0.6), (0, -0.2, 1.0), (0, 0.05, 2.4)], [0.36, 0.52, 0.44, 0.08], 16, 0.7), el("glass_canopy", (0, 0.12, 0.6), (0.26, 0.24, 0.5), 16, 10), cy("steel_gun", (0, 0, -0.9), (0, 2.5, -1.5), 0.06, 0.03, 8), el("glow_cool", (0, 2.55, -1.52), (0.13, 0.13, 0.13), 12, 8), cy("dark_trim", (0, -0.2, -1.9), (0, -0.2, -2.6), 0.34, 0.4, 18), cy("glow_cool", (0, -0.2, -2.55), (0, -0.2, -2.64), 0.32, 0.26, 18)]
b += sym([wing("paint_mark", [(0.1, 0.3, 0.9), (0.1, 0.1, -1.6), (2.0, 0.5, -2.3), (3.2, 0.9, -1.0)], 0.1), wing("paint_mark", [(0.04, 0.4, -0.7), (0.04, 0.2, -1.7), (0.7, 1.7, -2.1), (0.12, 2.3, -1.4)], 0.07), cy("steel_gun", (0.1, 0.3, 0.9), (3.2, 0.92, -1.0), 0.05, 0.03, 8), el("glow_cool", (3.24, 0.94, -1.0), (0.1, 0.1, 0.1), 10, 7), cy("steel_gun", (0.4, -0.25, 0.6), (0.4, -0.25, 1.9), 0.07, 0.045, 10)])
thing("skiff", b, ((0, 0.6, 0), 10, -140))

# a Builder sentinel: a masked core with stone blades that turn round it
core = [el("masonry_old", (0, 0, 0), (1.0, 1.15, 0.9), 26, 18), rg("brass_band", (0, 0, 0.2), (0, 0, 1), 0.86, 0.1, 36, 8), el("glow_cool", (0, 0.1, 0.78), (0.32, 0.4, 0.2), 18, 12), bx("glyph_old", (0, 0.72, 0.62), (0.9, 0.24, 0.3), 0.4, (-28, 0, 0)), bx("glyph_old", (0, -0.6, 0.66), (0.6, 0.24, 0.3), 0.4, (28, 0, 0)), cy("brass_band", (0, 1.0, 0), (0, 1.7, 0), 0.16, 0.03, 12), cy("brass_band", (0, -1.0, 0), (0, -1.6, 0), 0.16, 0.03, 12)]
blades = spun([wing("glyph_old", [(1.7, 0, 0.45), (1.7, 0, -0.5), (3.0, 0, -0.75), (3.5, 0, 0.1), (2.7, 0, 0.7)], 0.3), bx("glow_cool", (2.3, 0.17, 0.0), (0.9, 0.04, 0.1), 0.3)], 5, "z")
thing("sentinel", {"body": ((0, 0, 0), core, None), "blades": ((0, 0, 0), blades, None)}, ((0, 0, 0), 10, -140), 0.6)

# ------------------------------------------------------------ bigger traffic
# a mail freighter, 34 m long: a spine with racks of parcel pods
b = [bx("hull_white", (0, 0.4, 13.2), (5.2, 4.2, 6.4), 0.35, n=10), bx("hull_orange", (0, 2.0, 12.6), (4.4, 1.5, 4.6), 0.4, n=8), bx("glow_window", (0, 1.5, 16.2), (3.4, 0.7, 0.5), 0.4), bx("dark_trim", (0, 0.7, 16.35), (4.2, 0.3, 0.3), 0.3), bx("plates_steel", (0, 0, -1.5), (1.8, 1.8, 25.0), 0.2), bx("hull_white", (0, 0.2, -13.6), (6.4, 4.6, 5.2), 0.3, n=9), bx("hull_orange", (0, 2.4, -13.6), (3.0, 0.8, 4.4), 0.4)]
for i in range(4):
    z = 6.6 - i * 4.6
    for s in (1, -1):
        for y in (1.15, -1.15):
            m = ["canvas_card", "hull_orange", "hull_white", "hull_main"][(i + (s > 0) + (y > 0) * 2) % 4]
            b += [bx(m, (2.5 * s, y * 1.05, z), (2.9, 2.0, 3.9), 0.12, n=6), bx("dark_trim", (2.5 * s, y * 1.05, z), (3.0, 2.1, 0.2), 0.2), bx("dark_trim", (2.5 * s, y * 1.05, z + 1.5), (3.0, 2.1, 0.16), 0.2), bx("dark_trim", (2.5 * s, y * 1.05, z - 1.5), (3.0, 2.1, 0.16), 0.2)]
    b += [rg("plates_steel", (0, 0, z + 2.3), (0, 0, 1), 1.5, 0.18, 24, 6)]
for x, y in ((1.7, 1.1), (-1.7, 1.1), (1.7, -1.1), (-1.7, -1.1)):
    b += [cy("dark_trim", (x, y, -15.8), (x, y, -17.8), 0.9, 1.15, 24), cy("glow_cool", (x, y, -17.7), (x, y, -17.9), 1.0, 0.86, 24), rg("steel_gun", (x, y, -17.8), (0, 0, 1), 1.12, 0.1, 28, 6)]
b += [cy("steel_gun", (0, 2.6, 13), (0, 5.0, 12.4), 0.08, 0.03, 8), el("glow_eye", (0, 5.05, 12.4), (0.14, 0.14, 0.14), 10, 8)] + sym([bx("paint_mark", (2.66, 0.4, 13.6), (0.1, 0.8, 4.0), 0.2), cy("plates_steel", (2.4, -1.4, 14.5), (3.6, -2.2, 15.4), 0.16, n=10)])
thing("freighter", b, ((0, 0, 0), 62, -145), 1.4)

# the lane spire: the Builders' lightspeed gate, a tuning fork the size of a cathedral
b = [tb("masonry_old", [(0, -34, 0), (0, -26, 0), (0, -18, 0)], [2.0, 7.0, 9.0], 8), rg("brass_band", (0, -20, 0), (0, 1, 0), 9.6, 0.9, 48, 8), el("glow_cool", (0, -13, 0), (3.0, 3.0, 3.0), 28, 18), rg("brass_band", (0, -13, 0), (1, 0, 0), 4.6, 0.35, 44, 8), rg("brass_band", (0, -13, 0), (0, 1, 0), 5.4, 0.3, 44, 8)]
b += sym([tb("masonry_old", [(7.5, -19, 0), (13, -12, 0), (15.5, 0, 0), (15, 14, 0), (12.5, 28, 0), (10.5, 38, 0)], [4.4, 4.2, 3.6, 3.0, 2.2, 0.4], 6, 1.5), tb("glyph_old", [(12.2, -10, 0), (12.6, 0, 0), (12.2, 13, 0), (10.6, 26, 0)], [1.2, 1.3, 1.1, 0.7], 6, 2.2), tb("glow_cool", [(11.2, -9, 0), (11.5, 0, 0), (11.2, 12, 0), (10.0, 25, 0)], [0.25, 0.3, 0.28, 0.2], 8)] +
         [rg("brass_band", (x, y, 0), (0.12, 1, 0), r, 0.4, 32, 8, 1.4) for x, y, r in ((14.8, -6, 5.6), (15.4, 6, 5.0), (14.2, 18, 4.1), (12.4, 29, 3.0))] + [wing("masonry_old", [(18.5, -6, 0), (17.5, 6, 0), (27, 12, 0), (30, 4, 0)], 1.6), wing("masonry_old", [(17.2, 10, 0), (16.0, 20, 0), (22, 25, 0), (24, 19, 0)], 1.2), bx("glow_cool", (23.5, 5.6, 0.7), (8.0, 0.35, 0.3), 0.3, (0, 0, 22))])
thing("spire", b, ((0, 0, 0), 130, -20), 4.0, 14)

# a way station: a turning wheel on a spindle, with docks and solar wings
hub = [tb("hull_white", [(0, -20, 0), (0, -14, 0), (0, -5, 0), (0, 5, 0), (0, 12, 0), (0, 18, 0)], [1.6, 3.4, 5.4, 5.4, 3.2, 1.0], 28), rg("hull_orange", (0, -5, 0), (0, 1, 0), 5.6, 0.5, 40, 8), rg("hull_orange", (0, 5, 0), (0, 1, 0), 5.6, 0.5, 40, 8), cy("steel_gun", (0, 18, 0), (0, 30, 0), 0.3, 0.08, 10), el("glow_eye", (0, 30.3, 0), (0.6, 0.6, 0.6), 14, 10), el("glass_canopy", (0, 12.5, 0), (4.2, 3.0, 4.2), 28, 16)]
hub += spun([bx("glow_window", (5.3, 0, 0), (0.5, 1.3, 1.6), 0.3), bx("glow_window", (4.6, -9, 0), (0.6, 0.9, 1.2), 0.3)], 8, "y")
hub += spun([bx("plates_steel", (13, -15, 0), (20, 0.7, 0.7), 0.3), bx("solar_panel", (17, -15, 5.2), (11, 0.25, 8.4), 0.05), bx("solar_panel", (17, -15, -5.2), (11, 0.25, 8.4), 0.05), bx("dark_trim", (17, -15.1, 5.2), (11.4, 0.2, 8.8), 0.05), bx("dark_trim", (17, -15.1, -5.2), (11.4, 0.2, 8.8), 0.05)], 2, "y")
wheel = [rg("hull_white", (0, 0, 0), (0, 1, 0), 24, 2.4, 72, 14, 1.2), rg("hull_orange", (0, 2.5, 0), (0, 1, 0), 24, 0.6, 72, 8), rg("dark_trim", (0, -2.6, 0), (0, 1, 0), 24, 0.6, 72, 8)]
wheel += spun([cy("plates_steel", (5, 0, 0), (22, 0, 0), 0.9, 0.9, 12)], 4, "y") + spun([bx("glow_window", (26.3, 0.4, 0), (0.5, 0.8, 2.0), 0.3)], 28, "y") + spun([bx("hull_dark", (24, -3.6, 0), (3.6, 1.8, 4.4), 0.3), bx("glow_cool", (24, -4.6, 0), (2.4, 0.2, 3.0), 0.3)], 4, "y")
thing("station", {"hub": ((0, 0, 0), hub, None), "wheel": ((0, 0, 0), wheel, None)}, ((0, 0, 0), 110, -30), 3.0, 14)

# ------------------------------------------------------------ hazards and salvage
b = [el("hull_dark", (0, 0, 0), (1.0, 1.0, 1.0), 26, 18), rg("paint_mark", (0, 0, 0), (0, 1, 0), 1.0, 0.12, 36, 8), el("glow_eye", (0, 1.02, 0), (0.26, 0.14, 0.26), 14, 8), el("glow_eye", (0, -1.02, 0), (0.26, 0.14, 0.26), 14, 8)]
for k in range(14):
    y = 1 - 2 * (k + 0.5) / 14
    a = k * 2.399
    r = math.sqrt(1 - y * y)
    d = (r * math.cos(a), y, r * math.sin(a))
    b.append(cy("steel_gun", tuple(q * 0.95 for q in d), tuple(q * 1.5 for q in d), 0.13, 0.03, 10))
thing("mine", b, ((0, 0, 0), 5.5, -30), 0.4)

b = [cy("hull_white", (0, 0, -0.9), (0, 0, 0.9), 0.62, 0.62, 24), el("hull_orange", (0, 0, 0.9), (0.62, 0.62, 0.4), 24, 12), el("hull_orange", (0, 0, -0.9), (0.62, 0.62, 0.4), 24, 12), bx("glow_cool", (0, 0.6, 0), (0.3, 0.12, 1.0), 0.3)] + [rg("dark_trim", (0, 0, z), (0, 0, 1), 0.64, 0.05, 28, 6) for z in (-0.6, 0, 0.6)]
b += spun([wing("solar_panel", [(0.6, 0, 0.6), (0.6, 0, -0.6), (1.9, 0, -0.6), (1.9, 0, 0.6)], 0.08)], 2, "y")
thing("pod", b, ((0, 0, 0), 5.5, -30), 0.4)


def rock(seed, r, squash, craters=6, rough=0.24, nu=44, nv=28):
    rr = random.Random(seed)
    cs = [(Vector((rr.gauss(0, 1), rr.gauss(0, 1), rr.gauss(0, 1))).normalized(), rr.uniform(0.22, 0.5)) for _ in range(craters)]
    cut = [(Vector((rr.gauss(0, 1), rr.gauss(0, 1), rr.gauss(0, 1))).normalized(), rr.uniform(0.7, 0.9)) for _ in range(7)]
    v, f = ellipsoid(Vector(), (1, 1, 1), nu, nv)
    out = []
    for q in v:
        d = q.normalized()
        k = 1 + noise.fractal(d * 1.3 + Vector((seed, 0, 0)), 1.0, 2.0, 5) * rough * 1.6
        for c, w in cs:
            a = d.angle(c) / w
            if a < 1.35:
                k += (-0.17 * (1 - a * a) if a < 1 else 0.055 * (1 - abs(a - 1.12) / 0.23)) * w * 2.0
        p_ = d * k
        for n, e in cut:
            t = p_.dot(n) - e
            if t > 0:
                p_ = p_ - n * t * 0.8
        p_ = p_ * (1 + noise.noise(d * 9 + Vector((seed, 3, 0))) * 0.022)
        out.append(Vector((p_.x * r * squash[0], p_.y * r * squash[1], p_.z * r * squash[2])))
    return out, f, "rock_grey"


thing("asteroid_a", [rock(3, 1.0, (1.25, 0.95, 0.85))], ((0, 0, 0), 4.6, -30), 0.4)
thing("asteroid_b", [rock(8, 1.0, (0.85, 1.0, 1.1), 9, 0.3)], ((0, 0, 0), 4.6, -30), 0.4)
b = [rock(14, 1.0, (1.0, 0.8, 1.2), 4, 0.34)]
for k in range(9):
    d = Vector((R.gauss(0, 1), R.gauss(0, 1), R.gauss(0, 1))).normalized()
    q = (d.x * 0.72, d.z * 0.6, -d.y * 0.85)
    b.append(tb("ice_core", [q, tuple(c * 1.5 for c in q), tuple(c * R.uniform(1.75, 2.0) for c in q)], [0.17, 0.14, 0.01], 6))
thing("asteroid_ice", b, ((0, 0, 0), 5.2, -30), 0.4)

# wreckage: a broken stern, a torn bow, and a rib cage of a hull
b = [bx("rust_old", (0, 0, 0), (9, 7, 12), 0.18, n=7), bx("plates_steel", (0, 3.4, -1), (7, 1.6, 9), 0.25)] + [cy("dark_trim", (x, y, -6), (x, y, -9), 1.5, 1.9, 20) for x, y in ((2.4, 1.2), (-2.4, 1.2), (0, -1.9))] + [tb("rust_old", [(math.cos(a) * 4.0, math.sin(a) * 3.0, 5.5), (math.cos(a) * 4.4, math.sin(a) * 3.4, 8), (math.cos(a) * (3.4 + k % 3), math.sin(a) * 3.0, 9 + (k * 7) % 5)], [0.5, 0.35, 0.05], 5) for k, a in enumerate([i * math.tau / 11 for i in range(11)])] + [bx("hull_main", (4.6, 1, -1), (0.3, 1.2, 8), 0.2), bx("dark_trim", (0, 0, 6.05), (7.6, 5.6, 0.4), 0.1)]
thing("wreck_stern", b, ((0, 0, 0), 38, -40), 2.0, 14)
b = [rg("rust_old", (0, 0, -12 + k * 4.0), (0, 0, 1), 6.2 - 0.5 * abs(k - 3), 0.42, 26, 6) for k in range(7)] + [bx("rust_old", (0, -5.6, 0), (1.4, 0.8, 28), 0.3), bx("plates_steel", (3.4, 4.2, -4), (4.4, 0.3, 9), 0.2, (0, 0, -40)), bx("hull_main", (-5.4, 1.4, 4), (0.3, 4.6, 7), 0.2, (0, 0, 14)), bx("plates_steel", (-3.0, -4.6, 5), (4.2, 0.3, 8), 0.2, (0, 0, -36)), tb("dark_trim", [(1, -4, 10), (2, 0, 6), (0, 2, 0), (-2, 1, -8)], [0.3, 0.25, 0.25, 0.2], 7)]
thing("wreck_ribs", b, ((0, 0, 0), 44, -50), 2.0, 14)

# the carrier: Krell's flagship, 190 m long, in the shape of an anvil
b = [bx("hull_dark", (0, 0, -10), (34, 16, 120), 0.12, n=9), bx("hull_main", (0, 8.5, -8), (24, 5, 96), 0.2, n=8), bx("plates_steel", (0, -9, -14), (22, 6, 92), 0.2, n=8), bx("hull_dark", (0, 0, 66), (52, 13, 40), 0.18, n=9), bx("hull_main", (0, 5.8, 66), (44, 3.4, 34), 0.25), bx("dark_trim", (0, -1, 87), (30, 6.5, 2.4), 0.2), bx("glow_cool", (0, -1, 88), (27, 4.4, 1.2), 0.2),
     bx("hull_dark", (0, 17, -46), (15, 13, 22), 0.25, n=8), bx("plates_steel", (0, 25, -47), (22, 4.4, 12), 0.35), bx("glow_window", (0, 25.2, -40.8), (17, 1.3, 0.7), 0.3), cy("steel_gun", (3, 27, -50), (3, 40, -52), 0.4, 0.1, 8), cy("steel_gun", (-4, 27, -50), (-4, 36, -51), 0.4, 0.1, 8)]
for k in range(9):
    b += sym([bx("glow_window", (17.1, 2.0 - (k % 2) * 3.0, -56 + k * 12), (0.4, 0.8, 5.0), 0.3), bx("plates_steel", (17.2, 5.5, -58 + k * 12), (1.2, 1.4, 8.6), 0.3), bx("dark_trim", (12.4, 11.0, -50 + k * 10), (1.8, 1.0, 5.0), 0.3)])
b += sym([wing("hull_dark", [(16, -1, 30), (16, -1, -56), (46, -5, -70), (50, -5.5, -34)], 5.0), wing("hull_main", [(30, -1.4, 6), (30, -1.4, -60), (35, -2.2, -62), (36, -2.4, -2)], 5.6), bx("hull_dark", (48, -5, -54), (8, 9, 44), 0.25), bx("glow_eye", (48, -1, -31.6), (5, 0.9, 0.7), 0.3)])
for x, y in ((9, 3), (-9, 3), (9, -5), (-9, -5), (48, -5), (-48, -5)):
    b += [cy("dark_trim", (x, y, -68), (x, y, -80), 4.6 if abs(x) < 20 else 3.6, 5.6 if abs(x) < 20 else 4.4, 28), cy("glow_engine", (x, y, -79.4), (x, y, -80.4), 5.0 if abs(x) < 20 else 3.9, 4.2 if abs(x) < 20 else 3.2, 28), rg("steel_gun", (x, y, -80), (0, 0, 1), 5.5 if abs(x) < 20 else 4.3, 0.4, 32, 6)]
thing("carrier", b, ((0, 4, 0), 300, -145), 8.0, 12)

t_ = {"base": ((0, 0, 0), [cy("hull_dark", (0, 0, 0), (0, 0.8, 0), 2.2, 1.9, 28), rg("steel_gun", (0, 0.8, 0), (0, 1, 0), 1.8, 0.14, 36, 8)], None), "head": ((0, 0.9, 0), [bx("hull_main", (0, 0.8, -0.2), (2.5, 1.5, 2.8), 0.4, n=8), bx("glow_eye", (0, 1.15, 1.2), (1.2, 0.2, 0.14), 0.4)] + sym([tb("steel_gun", [(0.6, 0.7, 1.0), (0.6, 0.7, 2.6), (0.6, 0.7, 4.0)], [0.32, 0.2, 0.17], 14), rg("dark_trim", (0.6, 0.7, 3.9), (0, 0, 1), 0.2, 0.07)]), None)}
thing("turret", t_, ((0, 1.2, 0), 11, -140), 0.8)
thing("shield_node", [cy("hull_dark", (0, 0, 0), (0, 1.0, 0), 2.4, 1.8, 28), tb("plates_steel", [(0, 1, 0), (0, 2.2, 0), (0, 3.4, 0)], [1.1, 0.7, 0.9], 18), el("glow_cool", (0, 4.4, 0), (1.3, 1.3, 1.3), 24, 16)] + spun([tb("steel_gun", [(1.7, 0.8, 0), (2.2, 3.0, 0), (1.5, 5.4, 0), (0.5, 6.2, 0)], [0.22, 0.2, 0.16, 0.06], 10)], 4, "y"), ((0, 3, 0), 14, -30), 0.8)
