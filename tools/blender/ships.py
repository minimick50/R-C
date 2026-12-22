"""Builds the Kestrel (Jax's ship) and the Krell frigate. Run: python ships.py <out_dir> [preview_dir] [name ...]"""
import sys, os, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from common import *  # noqa: E402,F403

OUT, PREV, ONLY = sys.argv[1], (sys.argv[2] if len(sys.argv) > 2 else ""), sys.argv[3:]
reset()
paint(hull_cream=((0.93, 0.91, 0.85), 0.35, 0.15), paint_orange=((0.95, 0.5, 0.15), 0.4, 0.15), paint_navy=((0.16, 0.24, 0.4), 0.45, 0.15), metal_frame=((0.42, 0.44, 0.48), 0.38, 0.85), steel_petal=((0.55, 0.55, 0.58), 0.35, 0.9),
      brass_fit=((0.82, 0.62, 0.32), 0.3, 0.9), dark_trim=((0.1, 0.11, 0.13), 0.6, 0.2), rubber_pad=((0.1, 0.1, 0.11), 0.85, 0), glass_canopy=((0.3, 0.65, 0.9), 0.05, 0), glow_burn=((0.35, 0.88, 1.0), 0.2, 0, 4.5), glow_bay=((1.0, 0.76, 0.45), 0.2, 0, 1.6),
      glow_head=((1.0, 0.95, 0.8), 0.2, 0, 4.0), glow_tail=((1.0, 0.2, 0.15), 0.2, 0, 3.0), deck_ramp=((0.3, 0.31, 0.34), 0.6, 0.5), wood_crate=((0.62, 0.45, 0.27), 0.8, 0), leather_seat=((0.75, 0.36, 0.14), 0.6, 0), canvas_net=((0.55, 0.5, 0.4), 0.9, 0),
      plates_krell=((0.25, 0.26, 0.3), 0.45, 0.5), paint_krell=((0.95, 0.72, 0.15), 0.42, 0.2), hull_krell=((0.34, 0.35, 0.39), 0.45, 0.4), glow_krell=((1.0, 0.5, 0.15), 0.2, 0, 3.0))


def want(n):
    return not ONLY or n in ONLY


def zring(z, cy_, hw, hh, p, n=48, cx=0.0):
    return ring(G(cx, cy_, z), G(1, 0, 0), G(0, 1, 0), hw, hh, n, p)


def skinf(verts, faces, fn):
    ms = []
    for f in faces:
        c = sum((verts[i] for i in f), Vector()) / len(f)
        ms.append(fn(c.x, c.z, -c.y))
    return verts, faces, ms


def dense(keys, step):
    zs = []
    z = keys[0][0]
    while z < keys[-1][0]:
        zs.append(z)
        z += step
    zs.append(keys[-1][0])
    return [(z, catmull(keys, z)) for z in zs]


def wing(keys, mat, tipmat, tipx, n=28):
    """keys: (x, (y, z, chord, thickness))."""
    secs = [ring(G(x, y, z), G(0, 0, 1), G(0, 1, 0), c * 0.5, t * 0.5, n, 2.4) for x, (y, z, c, t) in dense(keys, 0.3)]
    v, f = loft(secs, n)
    return skinf(v, f, lambda x, y, z: tipmat if abs(x) > tipx else mat)


if want("kestrel"):
    t = Thing("kestrel")
    keys = [(-4.5, (3.52, 1.95, 1.28)), (-3.6, (3.52, 2.12, 1.4)), (-1.0, (3.52, 2.2, 1.44)), (2.0, (3.5, 2.16, 1.42)), (4.4, (3.4, 1.9, 1.28)), (6.2, (3.24, 1.48, 1.02)), (7.8, (3.04, 0.98, 0.7)), (8.8, (2.9, 0.55, 0.4)), (9.3, (2.84, 0.2, 0.16))]
    secs = [zring(-2.3, 3.36, 1.22, 0.96, 5), zring(-4.42, 3.36, 1.22, 0.96, 5), zring(-4.56, 3.36, 1.34, 1.08, 5), zring(-4.62, 3.46, 1.75, 1.12, 3.6)] + [zring(z, a, b, c, 3.0) for z, (a, b, c) in dense(keys, 0.42)]
    v, f = loft(secs, 48)
    b = [skinf(v, f, lambda x, y, z: "dark_trim" if z > 99 else ("glow_bay" if z < -2.25 and z > -2.4 and abs(x) < 1.2 and 2.45 < y < 4.3 else ("dark_trim" if z < -2.2 and abs(x) < 1.25 and 2.4 < y < 4.4 and z > -4.55 else
                                          ("paint_orange" if (2.72 < y < 3.12 and -4.6 < z < 4.2) or z > 8.35 else ("metal_frame" if y < 2.42 else "hull_cream")))))]
    b.append((lambda q: q)(bx("paint_orange", (0, 4.93, -0.6), (1.5, 0.12, 6.6), 0.35, n=8)))
    for x in (-0.55, 0.55):
        b.append(bx("metal_frame", (x, 5.02, -0.6), (0.08, 0.08, 6.2), 0.4))
    b += [bx("paint_navy", (-1.98, 4.0, 1.9), (0.42, 0.9, 1.5), 0.25, (0, 0, 14)), bx("dark_trim", (2.12, 3.6, -2.4), (0.14, 0.7, 1.0), 0.3), bx("dark_trim", (-2.12, 3.6, -2.4), (0.14, 0.7, 1.0), 0.3)]
    for s in (1, -1):
        for k in range(4):
            b.append(bx("metal_frame", (2.17 * s, 3.4 + k * 0.14, -2.4), (0.09, 0.06, 0.92), 0.4))
    # canopy frame, cockpit and nose lamps
    b += [rg("metal_frame", (0, 4.28, 5.35), (0, 1, 0.2), 1.0, 0.07, 48, 8), bx("dark_trim", (0, 4.2, 5.3), (1.7, 0.25, 2.6), 0.5), bx("dark_trim", (0, 4.42, 6.3), (1.4, 0.3, 0.5), 0.5, (25, 0, 0)), bx("glow_burn", (0.25, 4.6, 6.18), (0.4, 0.14, 0.05), 0.5, (25, 0, 0))]
    b = [q if i != len(b) - 4 else ([Vector((p.x, (p.y + 5.35) * 1.55 - 5.35, p.z)) for p in q[0]], q[1], q[2]) for i, q in enumerate(b)]
    for s in (1, -1):
        b += [bx("leather_seat", (0.42 * s, 4.48, 4.75), (0.5, 0.18, 0.5), 0.6), bx("leather_seat", (0.42 * s, 4.8, 4.5), (0.5, 0.62, 0.18), 0.6, (-10, 0, 0)), el("glow_head", (0.92 * s, 2.98, 7.55), (0.17, 0.17, 0.2), 16, 10), rg("brass_fit", (0.92 * s, 2.98, 7.6), (0.35 * s, 0, 1), 0.19, 0.045, 24)]
        b += [cy("dark_trim", (1.1 * s, 2.28, 4.6), (1.1 * s, 2.2, 6.0), 0.1, 0.08), rg("metal_frame", (1.1 * s, 2.2, 5.9), (0, 0, 1), 0.1, 0.03, 18, 6), el("glow_tail", (1.55 * s, 4.25, -4.56), (0.12, 0.09, 0.06), 12, 8)]
    b += [cy("metal_frame", (-0.9, 4.75, 1.4), (-0.95, 5.9, 1.1), 0.035, 0.015, 8), el("brass_fit", (-0.95, 5.92, 1.1), (0.06, 0.06, 0.06), 10, 8), cy("metal_frame", (0.95, 4.75, 1.8), (0.95, 5.05, 1.8), 0.09, 0.09), el("hull_cream", (0.95, 5.15, 1.85), (0.42, 0.1, 0.42), 24, 10, rot=(-28, 20, 0))]
    # wings, fin and engines
    for s in (1, -1):
        b.append(wing([(1.7 * s, (3.35, -0.9, 4.0, 0.62)), (3.2 * s, (3.62, -0.9, 3.7, 0.5)), (4.8 * s, (3.6, -1.05, 3.2, 0.4)), (6.2 * s, (3.2, -1.4, 2.5, 0.3)), (7.0 * s, (2.8, -1.8, 1.6, 0.2)), (7.25 * s, (2.62, -2.0, 0.8, 0.1))] if s > 0 else
                      [(-7.25, (2.62, -2.0, 0.8, 0.1)), (-7.0, (2.8, -1.8, 1.6, 0.2)), (-6.2, (3.2, -1.4, 2.5, 0.3)), (-4.8, (3.6, -1.05, 3.2, 0.4)), (-3.2, (3.62, -0.9, 3.7, 0.5)), (-1.7, (3.35, -0.9, 4.0, 0.62))], "hull_cream", "paint_orange", 5.35))
        b.append(bx("paint_navy", (4.1 * s, 3.63, -2.55), (2.0, 0.12, 0.55), 0.5, (6, 0, -2 * s)))
        eng = [(-1.55, (3.0, 0.35, 0.35)), (-1.7, (3.0, 0.74, 0.74)), (-1.95, (3.0, 0.98, 0.98)), (-2.5, (3.0, 1.02, 1.02)), (-3.8, (3.0, 0.98, 0.98)), (-4.6, (3.0, 0.86, 0.86))]
        ks = sorted(eng)
        v, f = loft([zring(z, a, r, r2, 2.0, 32, 2.7 * s) for z, (a, r, r2) in dense(ks, 0.2)], 32)
        b.append(skinf(v, f, lambda x, y, z: "paint_orange" if z > -2.3 or -3.55 > z > -3.8 else "metal_frame"))
        b += [rg("brass_fit", (2.7 * s, 3.0, -2.35), (0, 0, 1), 1.02, 0.05, 40), rg("dark_trim", (2.7 * s, 3.0, -4.62), (0, 0, 1), 0.8, 0.09, 40)]
        for k in range(10):
            a = 2 * math.pi * k / 10
            b.append(bx("steel_petal", (2.7 * s + math.cos(a) * 0.76, 3.0 + math.sin(a) * 0.76, -4.95), (0.12, 0.44, 0.75), 0.4, (-9 * math.sin(a), 9 * math.cos(a), math.degrees(a)), 4))
    fin = [ring(G(0, y, z), G(0, 0, 1), G(1, 0, 0), c * 0.5, th * 0.5, 24, 2.4) for y, (z, c, th) in dense([(4.6, (-2.4, 3.2, 0.42)), (5.6, (-3.0, 2.6, 0.34)), (6.6, (-3.75, 1.8, 0.24)), (7.0, (-4.1, 1.0, 0.12))], 0.2)]
    v, f = loft(fin, 24)
    b += [skinf(v, f, lambda x, y, z: "hull_cream" if 5.35 < y < 5.75 else "paint_orange"), el("glow_tail", (0, 7.02, -4.1), (0.07, 0.07, 0.12), 10, 8)]
    # cargo bay: parcels in a net, a hammock's edge and a warm lamp
    b += [bx("wood_crate", (-0.7, 2.72, -2.9), (0.7, 0.6, 0.7), 0.15), bx("paint_orange", (0.6, 2.62, -2.8), (0.8, 0.4, 0.6), 0.2), bx("wood_crate", (0.55, 3.02, -2.85), (0.5, 0.4, 0.5), 0.15, (0, 20, 0)), bx("canvas_net", (-0.72, 3.18, -2.9), (0.55, 0.32, 0.5), 0.5), el("glow_bay", (0, 4.1, -3.3), (0.16, 0.1, 0.16), 12, 8)]
    t.part("hull", (0, 0, 0), b)
    t.part("glass", (0, 0, 0), [([p for p in v_], f_, m_) for v_, f_, m_ in [el("glass_canopy", (0, 4.3, 5.35), (1.02, 0.98, 1.62), 40, 24)]])
    t.part("burners", (0, 0, 0), [tb("glow_burn", [(2.7 * s, 3.0, -4.5), (2.7 * s, 3.0, -4.9), (2.7 * s, 3.0, -5.35)], [0.62, 0.5, 0.08], 24, 1.0, (0, 1, 0)) for s in (1, -1)])
    ln = math.hypot(2.0, 2.8)
    r = [bx("deck_ramp", (0, 0, -1.72), (2.6, 0.14, 3.44), 0.2, n=7)] + [bx("metal_frame", (1.28 * s, 0.05, -1.72), (0.12, 0.22, 3.44), 0.3) for s in (1, -1)] + [bx("paint_orange", (0, 0.09, -0.5 - k * 0.6), (2.1, 0.05, 0.12), 0.4) for k in range(5)]
    ob = t.part("ramp", (0, 2.17, -4.5), r)
    ob.rotation_euler = godot_euler(-36, 0, 0).to_euler()
    g = []
    for s in (1, -1):
        for z in (-2.5, 3.0):
            g += [cy("steel_petal", (1.6 * s, 0.2, z), (1.55 * s, 2.5, z), 0.11, 0.14), cy("metal_frame", (1.57 * s, 1.2, z), (1.55 * s, 2.5, z), 0.18, 0.2), cy("metal_frame", (1.6 * s, 0.7, z), (1.35 * s, 2.3, z - 0.8), 0.06, 0.06, 10), bx("rubber_pad", (1.6 * s, 0.1, z), (0.8, 0.2, 0.9), 0.5), rg("brass_fit", (1.59 * s, 0.4, z), (0, 1, 0), 0.13, 0.04, 20)]
    t.part("gear", (0, 0, 0), g)
    t.part("tail_door", (0, 0, 0), [bx("hull_cream", (0, 3.36, -4.55), (2.4, 1.9, 0.14), 0.3, n=8), bx("paint_orange", (0, 2.95, -4.64), (2.3, 0.3, 0.06), 0.4), bx("dark_trim", (0, 3.6, -4.64), (0.9, 0.3, 0.05), 0.4), bx("glow_head", (0, 3.6, -4.67), (0.74, 0.16, 0.03), 0.4)])
    t.save(OUT, PREV, distance=1.2, samples=20, view=((0, 3.2, 0.8), 21.0, -38))

if want("frigate"):
    t = Thing("krell_frigate")
    # The same footprint as the old blocks: about 24 wide, 33 long, 10 tall, nose towards +Z
    keys = [(-15.0, (5.4, 3.4, 2.4)), (-13.0, (5.4, 4.2, 2.9)), (-4.0, (5.3, 4.5, 3.1)), (4.0, (5.1, 4.2, 2.8)), (10.0, (4.7, 3.2, 2.1)), (14.5, (4.2, 1.9, 1.3)), (16.8, (3.9, 0.8, 0.6))]
    v, f = loft([zring(z, a, w, h, 5.5, 40) for z, (a, w, h) in dense(keys, 1.0)], 40)
    b = [skinf(v, f, lambda x, y, z: "paint_krell" if 5.6 < y < 6.5 and abs(x) > 1.0 and z < 1.0 else ("plates_krell" if y < 3.6 else "hull_krell"))]
    b += [bx("plates_krell", (0, 2.6, 9.0), (4.2, 1.6, 7.0), 0.3, (-4, 0, 0), 8), bx("hull_krell", (0, 8.6, -6.0), (5.0, 2.4, 6.0), 0.3, n=8), bx("glow_krell", (0, 9.0, -2.98), (3.8, 0.5, 0.2), 0.4), bx("paint_krell", (0, 9.95, -6.2), (3.4, 0.5, 4.4), 0.35), cy("metal_frame", (1.6, 9.8, -7.5), (1.6, 12.4, -8.0), 0.12, 0.06), cy("metal_frame", (-1.2, 9.8, -7.5), (-1.2, 11.4, -8.0), 0.3, 0.12)]
    for s in (1, -1):
        b += [bx("hull_krell", (6.4 * s, 5.2, -3.0), (6.2, 0.9, 8.0), 0.3, (0, 0, -7 * s), 7), bx("paint_krell", (9.6 * s, 4.7, -3.0), (1.2, 1.5, 8.6), 0.35, (0, 0, -7 * s), 7), cy("plates_krell", (9.8 * s, 4.3, -10.5), (9.8 * s, 4.3, 1.0), 1.5, 1.3, 28), rg("paint_krell", (9.8 * s, 4.3, -1.2), (0, 0, 1), 1.42, 0.16, 36), rg("dark_trim", (9.8 * s, 4.3, -10.6), (0, 0, 1), 1.35, 0.25, 36),
              cy("glow_krell", (9.8 * s, 4.3, -10.75), (9.8 * s, 4.3, -10.5), 1.1, 1.2, 28), cy("dark_trim", (2.2 * s, 3.4, 11.5), (2.2 * s, 3.2, 16.0), 0.28, 0.22), cy("glow_krell", (2.4 * s, 5.4, -15.2), (2.4 * s, 5.4, -14.8), 1.2, 1.3, 28), rg("dark_trim", (2.4 * s, 5.4, -15.1), (0, 0, 1), 1.35, 0.25, 32)]
        for k in range(5):
            b.append(bx("glow_krell", (4.45 * s, 4.6, 4.0 - k * 2.6), (0.16, 0.45, 1.1), 0.4, n=3))
            b.append(bx("metal_frame", (3.0 * s, 8.1, 3.0 - k * 1.4), (1.2, 0.4, 0.8), 0.3, n=3))
        for z in (-9.0, 6.0):
            b += [cy("metal_frame", (3.0 * s, 0.2, z), (3.0 * s, 3.4, z), 0.35, 0.45), bx("dark_trim", (3.0 * s, 0.2, z), (2.0, 0.4, 2.4), 0.4)]
    t.part("hull", (0, 0, 0), b)
    t.save(OUT, PREV, distance=2.5, samples=16, view=((0, 5, 0), 46.0, -38))
