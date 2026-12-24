"""Builds the Tuppence (Jax's ship) and the Krell frigate. Run: python ships.py <out_dir> [preview_dir] [name ...]"""
import sys, os, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from common import *  # noqa: E402,F403
import numpy as np  # noqa: E402
from forge import X, Y, Z, groove, piece, span, studs, sym  # noqa: E402
from sculpt import V, blade, box, cap, disc, ell, hoop, smax, smin  # noqa: E402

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


if want("tuppence"):
    t = Thing("tuppence")
    span((-8.2, -0.2, -6.2), (8.2, 8.2, 10.4))
    KZ = [-4.62, -3.6, -1.0, 2.0, 4.4, 6.2, 7.8, 8.8, 9.35]
    KY = [3.50, 3.52, 3.52, 3.50, 3.40, 3.24, 3.04, 2.90, 2.84]
    KW = [1.78, 2.10, 2.20, 2.16, 1.92, 1.52, 1.04, 0.62, 0.22]
    KH = [1.16, 1.38, 1.44, 1.42, 1.28, 1.04, 0.74, 0.46, 0.18]

    def pod(Q):
        """The plain body of the ship, before its panels are cut."""
        z = np.clip(Q[:, 2], KZ[0], KZ[-1])
        w, h, y = np.interp(z, KZ, KW), np.interp(z, KZ, KH), np.interp(z, KZ, KY)
        k = ((np.abs(Q[:, 0]) / w) ** 3 + (np.abs(Q[:, 1] - y) / h) ** 3) ** (1 / 3)
        return smax((k - 1) * np.minimum(w, h) * 0.9, np.maximum(KZ[0] - Q[:, 2], Q[:, 2] - KZ[-1]), 0.12)

    def wings(Q):
        m = sym(Q)
        d, _ = blade(m, [(1.5, 3.36, -0.85), (3.2, 3.60, -0.95), (4.9, 3.58, -1.25), (6.3, 3.22, -1.75), (7.15, 2.78, -2.35)], [2.10, 1.86, 1.58, 1.20, 0.62], [0.34, 0.27, 0.21, 0.16, 0.10], (0, 0, 1))
        tip, _ = blade(m, [(6.85, 2.75, -2.2), (7.30, 3.10, -2.6), (7.62, 3.95, -3.35)], [0.80, 0.66, 0.20], [0.11, 0.10, 0.06], (0, 0.25, 1))
        return smin(d, tip, 0.18)

    def cuts(Q, d):
        """Panel joints: rings round the body, two long seams, and a hatch."""
        for z in (-3.0, -1.35, 0.55, 2.45, 4.15, 7.15):
            d = groove(d, Q[:, 2] - z, 0.028, 0.045)
        d = groove(d, np.abs(Q[:, 0]) - 0.98 - 0.05 * Q[:, 2] * (Q[:, 2] < 0), 0.026, 0.035)
        hatch = np.abs(np.abs(Q[:, 2] - 1.45) - 0.62)
        return groove(d, np.where((np.abs(Q[:, 1] - 3.75) < 0.55) & (np.abs(Q[:, 2] - 1.45) < 0.70), np.minimum(hatch, np.abs(np.abs(Q[:, 1] - 3.75) - 0.48)), 9.0), 0.022, 0.035)

    def bay(Q):
        return box(Q, (0, 3.36, -3.60), (1.20, 0.98, 1.32), 0.22)

    def hull(Q):
        m = sym(Q)
        d = pod(Q)
        d = smin(d, box(Q, (0, 4.72, -1.0), (0.98, 0.42, 3.1), 0.32), 0.45)          # the spine
        d = smin(d, ell(m, (1.72, 3.05, 3.2), (0.72, 0.62, 2.3)), 0.40)                # cheeks
        d = smin(d, ell(Q, (0, 2.72, 7.7), (0.85, 0.40, 1.35)), 0.30)                  # chin
        d = cuts(Q, smin(d, wings(Q), 0.42))
        w = wings(Q)
        flap = np.where((w < 0.12) & (m[:, 0] > 2.6) & (m[:, 0] < 6.2), np.abs(m[:, 2] + 2.05 + 0.10 * (m[:, 0] - 2.6)), 9.0)
        d = groove(groove(d, flap, 0.026, 0.04), np.where((w < 0.12) & (m[:, 2] < -2.0 - 0.1 * (m[:, 0] - 2.6)), np.abs(m[:, 0] - 4.4), 9.0), 0.026, 0.04)
        fin, _ = blade(Q, [(0, 4.55, -2.5), (0, 5.65, -3.15), (0, 6.65, -3.95), (0, 7.15, -4.55)], [1.75, 1.35, 0.88, 0.35], [0.24, 0.18, 0.12, 0.06], (0, 0.15, 1))
        d = smin(d, fin, 0.30)
        d = smax(d, -box(m, (2.32, 3.62, -2.4), (0.24, 0.30, 0.52), 0.08), 0.05)        # side vents
        return smax(d, -bay(Q), 0.06)

    def over(Q, thick, *limits):
        """A coat of paint standing slightly proud of the hull."""
        return smax(np.abs(smin(smin(pod(Q), ell(sym(Q), (1.72, 3.05, 3.2), (0.72, 0.62, 2.3)), 0.40), ell(Q, (0, 2.72, 7.7), (0.85, 0.40, 1.35)), 0.30)) - thick, np.max(np.stack(limits), axis=0), 0.02)

    def orange(Q):
        m = sym(Q)
        band = over(Q, 0.045, np.abs(Q[:, 1] - 2.93 - 0.035 * np.maximum(Q[:, 2], 0)) - 0.19, Q[:, 2] - 5.6, -4.5 - Q[:, 2])
        nose = over(Q, 0.05, 8.25 - Q[:, 2])
        deck = groove(box(Q, (0, 5.10, -0.9), (0.72, 0.10, 2.7), 0.07), np.abs(((Q[:, 2] + 0.9) / 1.35) % 1.0 - 0.5) * 1.35, 0.03, 0.05)
        tips = smax(wings(Q) - 0.03, 5.25 + 0.25 * (Q[:, 2] + 1.5) - m[:, 0], 0.03)
        stripe = smax(wings(Q) - 0.028, np.abs(m[:, 0] - 4.75 + 0.25 * (Q[:, 2] + 1.5)) - 0.11, 0.02)
        f, _ = blade(Q, [(0, 4.55, -2.5), (0, 5.65, -3.15), (0, 6.65, -3.95), (0, 7.15, -4.55)], [1.75, 1.35, 0.88, 0.35], [0.24, 0.18, 0.12, 0.06], (0, 0.15, 1))
        finp = smax(f - 0.03, 5.75 - Q[:, 1], 0.03)
        return np.min(np.stack([band, nose, deck, tips, stripe, finp]), axis=0)

    def iron(Q):
        m = sym(Q)
        belly = over(Q, 0.05, Q[:, 1] - 2.42, Q[:, 2] - 6.6)
        frame = hoop(np.stack([Q[:, 0], Q[:, 1], (Q[:, 2] - 5.35) / 1.62], axis=1), (0, 4.24, 0), (0, 1, 0), 1.03, 0.085, 0.085)
        bows = np.min(np.stack([np.maximum(np.abs(ell(Q, (0, 4.3, 5.35), (1.06, 1.02, 1.68))) - 0.035, np.maximum(np.abs(Q[:, 2] - z) - 0.05, 4.2 - Q[:, 1])) for z in (4.55, 5.75)]), axis=0)
        ridge = np.maximum(np.abs(ell(Q, (0, 4.3, 5.35), (1.06, 1.02, 1.68))) - 0.035, np.maximum(np.abs(Q[:, 0]) - 0.045, 4.4 - Q[:, 1]))
        rails = box(m, (0.60, 5.22, -0.9), (0.055, 0.06, 2.6), 0.03)
        lids = np.min(np.stack([box(m, (2.20, 3.42 + k * 0.135, -2.4), (0.10, 0.035, 0.46), 0.02) for k in range(4)]), axis=0)
        sill = smax(np.abs(bay(Q)) - 0.075, np.abs(Q[:, 2] + 4.62) - 0.11, 0.02)
        dish = np.minimum(cap(Q, (0.95, 4.7, 1.8), (0.95, 5.12, 1.8), 0.09), smax(np.abs(ell(Q, (0.95, 5.52, 1.98), (0.50, 0.42, 0.50))) - 0.03, (Q - V(0.95, 5.32, 1.92)) @ V(0, 0.92, 0.39), 0.02))
        ant = cap(Q, (-0.95, 4.7, 1.4), (-1.02, 6.05, 0.95), 0.045, 0.018)
        rv = studs([(1.62, 4.42, -0.35), (1.62, 4.42, 1.6), (1.66, 4.40, -2.2), (1.36, 4.22, 3.3), (0.86, 3.42, 7.0)], 0.055)(Q)
        return np.min(np.stack([belly, frame, bows, ridge, rails, lids, sill, dish, ant, rv]), axis=0)

    def nacelle(Q):
        m = sym(Q)
        c = m - V(2.72, 3.0, 0)
        r = np.hypot(c[:, 0], c[:, 1])
        zs = [-4.75, -4.1, -3.0, -1.6, -0.9, -0.55]
        R = np.interp(c[:, 2], zs, [0.86, 1.02, 1.12, 1.14, 1.05, 0.92])
        d = smax((r - R) * 0.9, np.maximum(-4.75 - c[:, 2], c[:, 2] + 0.55), 0.12)
        d = smax(d, -smax(r - 0.80, -1.75 - c[:, 2], 0.1), 0.06)
        for z in (-1.45, -2.45, -3.65):
            d = groove(d, c[:, 2] - z, 0.03, 0.05)
        scoop = smax(ell(m, (2.72, 4.08, -2.2), (0.42, 0.34, 0.95)), -ell(m, (2.72, 4.10, -1.25), (0.28, 0.20, 0.55)), 0.04)
        pyl = box(m, (2.15, 3.35, -2.2), (0.55, 0.32, 1.35), 0.2)
        return smin(smin(d, scoop, 0.12), pyl, 0.18)

    def nac_iron(Q):
        m = sym(Q)
        c = m - V(2.72, 3.0, 0)
        r, a = np.hypot(c[:, 0], c[:, 1]), np.arctan2(c[:, 1], c[:, 0])
        lip = hoop(m, (2.72, 3.0, -0.60), Z, 0.875, 0.095, 0.13)
        rear = hoop(m, (2.72, 3.0, -4.72), Z, 0.86, 0.12, 0.16)
        fan_ = smax(np.abs(np.sin(a * 5.5 + c[:, 2] * 2.6)) * r * 0.24 - 0.045, np.maximum(np.maximum(np.abs(c[:, 2] + 1.45) - 0.16, r - 0.80), 0.18 - r), 0.02)
        hub = smax(ell(m, (2.72, 3.0, -1.5), (0.26, 0.26, 0.62)), -1.7 - m[:, 2], 0.03)
        guns = np.min(np.stack([cap(m, (4.55, 3.06, -1.2), (4.55, 3.06, 0.95), 0.085), cap(m, (4.55, 3.06, -2.0), (4.55, 3.06, -0.2), 0.20), hoop(m, (4.55, 3.06, 0.90), Z, 0.095, 0.04, 0.09), box(m, (4.55, 3.28, -1.1), (0.07, 0.24, 0.55), 0.04)]), axis=0)
        return np.min(np.stack([lip, rear, fan_, hub, guns]), axis=0)
    b = [piece("hull_cream", hull, 15000, 0.085, 0.4), piece("paint_orange", orange, 7000, 0.062, 0.3), piece("metal_frame", iron, 8000, 0.058, 0.3), piece("hull_cream", nacelle, 5200, 0.065, 0.3), piece("steel_petal", nac_iron, 5600, 0.045, 0.3),
         piece("dark_trim", lambda Q: np.min(np.stack([smax(np.abs(bay(Q)) - 0.05, -4.55 - Q[:, 2], 0.02), box(Q, (0, 4.18, 5.3), (0.85, 0.13, 1.35), 0.08), box(sym(Q), (2.12, 3.62, -2.4), (0.10, 0.32, 0.54), 0.05), disc(sym(Q), (2.72, 3.0, -1.82), Z, 0.84, 0.05, 0.03)]), axis=0), 1500, 0.06, 0.3),
         piece("glow_bay", lambda Q: box(Q, (0, 3.36, -2.36), (1.0, 0.75, 0.03), 0.02), 60, 0.06, 0.3), piece("brass_fit", lambda Q: np.min(np.stack([hoop(sym(Q), (2.72, 3.0, z), Z, r, 0.05, 0.08) for z, r in ((-1.05, 1.09), (-2.95, 1.125))] + [hoop(sym(Q), (0.94, 2.98, 7.62), (0.35, 0, 1), 0.20, 0.05)]), axis=0), 1500, 0.036, 0.25)]
    # cockpit, lamps and exhaust petals
    b += [bx("dark_trim", (0, 4.42, 6.3), (1.4, 0.3, 0.5), 0.5, (25, 0, 0)), bx("glow_burn", (0.25, 4.6, 6.18), (0.4, 0.14, 0.05), 0.5, (25, 0, 0)), el("glow_tail", (0, 7.2, -4.75), (0.08, 0.08, 0.14), 10, 8)]
    for s in (1, -1):
        b += [bx("leather_seat", (0.42 * s, 4.48, 4.75), (0.5, 0.18, 0.5), 0.6), bx("leather_seat", (0.42 * s, 4.8, 4.5), (0.5, 0.62, 0.18), 0.6, (-10, 0, 0)), el("glow_head", (0.94 * s, 2.98, 7.58), (0.18, 0.18, 0.2), 16, 10), el("glow_tail", (1.55 * s, 4.25, -4.62), (0.13, 0.10, 0.07), 12, 8)]
        for k in range(12):
            a = 2 * math.pi * k / 12
            b.append(bx("steel_petal", (2.72 * s + math.cos(a) * 0.80, 3.0 + math.sin(a) * 0.80, -5.02), (0.13, 0.40, 0.80), 0.35, (-9 * math.sin(a), 9 * math.cos(a), math.degrees(a)), 4))
    # cargo bay: parcels in a net, a hammock's edge and a warm lamp
    b += [bx("wood_crate", (-0.7, 2.72, -2.9), (0.7, 0.6, 0.7), 0.15), bx("paint_orange", (0.6, 2.62, -2.8), (0.8, 0.4, 0.6), 0.2), bx("wood_crate", (0.55, 3.02, -2.85), (0.5, 0.4, 0.5), 0.15, (0, 20, 0)), bx("canvas_net", (-0.72, 3.18, -2.9), (0.55, 0.32, 0.5), 0.5), el("glow_bay", (0, 4.1, -3.3), (0.16, 0.1, 0.16), 12, 8)]
    t.part("hull", (0, 0, 0), b)
    t.part("glass", (0, 0, 0), [([p for p in v_], f_, m_) for v_, f_, m_ in [el("glass_canopy", (0, 4.3, 5.35), (1.02, 0.98, 1.62), 40, 24)]])
    t.part("burners", (0, 0, 0), [tb("glow_burn", [(2.72 * s, 3.0, -4.5), (2.72 * s, 3.0, -4.9), (2.72 * s, 3.0, -5.35)], [0.62, 0.5, 0.08], 24, 1.0, (0, 1, 0)) for s in (1, -1)])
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
