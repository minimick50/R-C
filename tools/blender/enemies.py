"""Builds the robots and creatures of scripts/combat/enemy.gd as models with moving parts (assets/models/enemy_*.glb).

Part names match what enemy.gd animates: body, head, arm_l, arm_r, leg_l, leg_r, rotor_l, rotor_r, eye, glow.
Run:  python enemies.py <out_dir> [preview_dir] [name ...]
"""
import sys, os, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from common import *  # noqa: E402,F403
import numpy as np  # noqa: E402
from forge import X, Y, Z, groove, lathe, piece, span, studs, sym  # noqa: E402
from sculpt import V, ball, blade, box, cap, chain, disc, ell, hoop, smax, smin  # noqa: E402
from sculpt import noise as grain  # noqa: E402
from mathutils import noise  # noqa: E402

OUT, PREV, ONLY = sys.argv[1], (sys.argv[2] if len(sys.argv) > 2 else ""), sys.argv[3:]
reset()
YELLOW = (0.95, 0.72, 0.15)
paint(paint_body=(YELLOW, 0.42, 0.2), paint_red=((0.7, 0.28, 0.18), 0.45, 0.2), metal_frame=((0.36, 0.38, 0.42), 0.4, 0.8), dark_trim=((0.1, 0.1, 0.12), 0.55, 0.2),
      steel_claw=((0.62, 0.64, 0.68), 0.35, 0.85), glow_eye=((1.0, 0.45, 0.15), 0.2, 0, 4.0), glow_vent=((1.0, 0.75, 0.3), 0.2, 0, 2.0), rubber_hose=((0.08, 0.08, 0.09), 0.8, 0),
      stone_block=((0.44, 0.38, 0.34), 0.9, 0), brass_band=((0.82, 0.6, 0.3), 0.3, 0.9), glow_core=((1.0, 0.6, 0.2), 0.2, 0, 3.5),
      basalt_shell=((0.21, 0.17, 0.18), 0.85, 0), glow_magma=((1.0, 0.45, 0.12), 0.2, 0, 3.0), bone_tooth=((0.95, 0.93, 0.86), 0.5, 0),
      fur_coat=((0.86, 0.9, 0.95), 0.9, 0), skin_face=((0.45, 0.5, 0.6), 0.6, 0), horn_dark=((0.27, 0.24, 0.27), 0.5, 0.1), glow_ice=((0.45, 0.85, 1.0), 0.2, 0, 2.4), glow_iceeye=((0.5, 0.9, 1.0), 0.2, 0, 3.5),
      scales_hide=((0.22, 0.19, 0.31), 0.5, 0), skin_belly=((0.4, 0.35, 0.48), 0.6, 0), glow_stripe=((0.7, 0.45, 1.0), 0.2, 0, 2.8), glow_houndeye=((0.85, 0.6, 1.0), 0.2, 0, 4.0),
      chitin_shell=((0.82, 0.55, 0.28), 0.4, 0), skin_soft=((0.95, 0.82, 0.6), 0.7, 0), skin_maw=((0.42, 0.1, 0.12), 0.5, 0), chitin_fin=((0.5, 0.3, 0.18), 0.5, 0), glow_boreye=((1.0, 0.85, 0.3), 0.2, 0, 3.5),
      plates_shield=((0.36, 0.37, 0.41), 0.4, 0.7), glow_ring=((0.45, 1.0, 0.85), 0.2, 0, 3.0), glow_port=((0.5, 0.85, 1.0), 0.2, 0, 2.2), glass_pane=((0.55, 0.95, 1.0), 0.05, 0))


def want(n):
    return not ONLY or n in ONLY


def both(t, name, pivot, fn, parent=None, subdiv=0):
    """Makes the right part from fn() and the left one as its mirror image."""
    ps = fn()
    t.part(name + "_r", pivot, ps, parent, subdiv)
    t.part(name + "_l", (-pivot[0], pivot[1], pivot[2]), mirror_x(ps), parent, subdiv)


if want("scrapper"):
    # A walking dustbin with a temper: a riveted tub, a snapping jaw, a scowling visor and pincers
    t = Thing("enemy_scrapper")
    span((-0.75, -0.75, -0.65), (0.75, 1.15, 0.85))

    def tub(Q):
        d = smin(ell(Q, (0, 0.10, 0.0), (0.45, 0.40, 0.385)), box(Q, (0, 0.10, 0.0), (0.40, 0.24, 0.33), 0.13), 0.10)
        d = smin(d, ell(Q, (0, 0.44, -0.01), (0.335, 0.235, 0.300)), 0.09)
        d = groove(groove(d, Q[:, 1] - 0.335, 0.008, 0.012), np.abs(Q[:, 0]) - 0.245 - 0.12 * Q[:, 1], 0.006, 0.008)
        d = smax(d, -box(Q, (0, 0.515, 0.30), (0.215, 0.062, 0.14), 0.04), 0.014)
        return smax(d, -ell(Q, (0, -0.075, 0.42), (0.27, 0.095, 0.24)), 0.015)

    def stripes(Q):
        band = np.maximum(np.abs(Q[:, 1] - 0.155) - 0.090, np.abs(Q[:, 0]) - 0.36)
        diag = np.abs(((Q[:, 0] + Q[:, 1] * 0.75) / 0.155) % 1.0 - 0.5) * 0.155 - 0.038
        return smax(smax(np.abs(tub(Q)) - 0.007, np.maximum(band, diag), 0.005), 0.05 - Q[:, 2], 0.01)

    def iron(Q):
        m = sym(Q)
        jaw = smax(np.abs(ell(Q, (0, -0.145, 0.10), (0.375, 0.165, 0.375))) - 0.030, Q[:, 1] + 0.115, 0.014)
        jaw = smax(jaw, -Q[:, 2] - 0.08, 0.02)
        hinge = disc(m, (0.385, -0.120, 0.04), X, 0.085, 0.040, 0.015)
        brow, _ = blade(m, [(0.02, 0.560, 0.335), (0.13, 0.602, 0.315), (0.26, 0.655, 0.215)], [0.045, 0.052, 0.030], [0.022, 0.022, 0.018], (0, 1, 0.5))
        sock = hoop(m, (0.425, 0.155, 0.05), X, 0.115, 0.032)
        pipes = chain(m, [(0.17, 0.12, -0.38), (0.19, 0.30, -0.425), (0.19, 0.54, -0.44)], [0.062, 0.058, 0.066], 0.03)
        pipes = smax(pipes, -cap(m, (0.19, 0.48, -0.44), (0.19, 0.70, -0.44), 0.042), 0.006)
        belt = smax(tub(Q) - 0.018, np.abs(Q[:, 1] - 0.02) - 0.022, 0.008)
        rv = studs([(0.305, 0.285, 0.265), (0.345, 0.055, 0.215), (0.285, 0.40, 0.205), (0.12, 0.285, 0.37)], 0.022)(Q)
        return np.min(np.stack([jaw, hinge, brow, sock, pipes, belt, rv]), axis=0)

    def dark(Q):
        m = sym(Q)
        gut = ell(Q, (0, -0.02, 0.05), (0.33, 0.20, 0.31))
        hole = box(Q, (0, 0.515, 0.20), (0.20, 0.060, 0.05), 0.02)
        hose = chain(Q, [(0.13, 0.63, -0.10), (0.145, 0.80, -0.13), (0.20, 0.92, -0.10)], [0.018, 0.014, 0.012], 0.01)
        ribs = np.min(np.stack([hoop(m, (0.19, y, -0.43), Y, 0.066, 0.012) for y in (0.36, 0.42, 0.48)]), axis=0)
        return np.min(np.stack([gut, hole, hose, ribs]), axis=0)

    def fangs(Q):
        d = np.full(len(Q), 1e9)
        for k in range(7):
            x = -0.21 + 0.07 * k
            z = 0.10 + 0.355 * math.sqrt(max(0.0, 1 - (x / 0.375) ** 2))
            d = np.minimum(d, cap(Q, (x, -0.125, z), (x, -0.030 - 0.014 * (k % 2), z - 0.012), 0.026, 0.006))
        for k in range(6):
            x = -0.175 + 0.07 * k
            z = 0.345 * math.sqrt(max(0.0, 1 - (x / 0.42) ** 2)) + 0.03
            d = np.minimum(d, cap(Q, (x, 0.030, z), (x, -0.050, z + 0.010), 0.024, 0.006))
        return d
    t.part("body", (0, 0.85, 0), [piece("paint_body", tub, 3000, 0.013), piece("dark_trim", stripes, 900, 0.009), piece("metal_frame", iron, 3600, 0.011), piece("dark_trim", dark, 900, 0.012), piece("steel_claw", fangs, 1100, 0.008),
                                  piece("glow_eye", lambda Q: np.minimum(ball(Q, (0.205, 0.945, -0.095), 0.042), disc(sym(Q), (0.19, 0.50, -0.44), Y, 0.040, 0.008, 0.003)), 300, 0.008)])
    t.part("eye", (0, 1.36, 0.255), [piece("glow_eye", lambda Q: box(Q, (0, 0, 0), (0.175, 0.040, 0.026), 0.022), 260, 0.009)], "body")

    def arm(s):
        def up(Q):
            return np.minimum(chain(Q, [(0, 0, 0.0), (0.03, -0.015, 0.12), (0.02, -0.03, 0.28)], [0.082, 0.052, 0.060], 0.03), np.min(np.stack([hoop(Q, (0.025, -0.02, z), Z, 0.056, 0.014) for z in (0.09, 0.13, 0.17)]), axis=0))

        def mitt(Q):
            d = smin(box(Q, (0.02, -0.03, 0.33), (0.105, 0.105, 0.115), 0.055), ball(Q, (0.02, -0.03, 0.40), 0.085), 0.03)
            return groove(d, Q[:, 2] - 0.30, 0.006, 0.010)

        def pinch(Q):
            a, _ = blade(Q, [(0.095, -0.03, 0.40), (0.175, -0.02, 0.50), (0.170, -0.01, 0.62), (0.070, 0.0, 0.725)], [0.058, 0.062, 0.052, 0.014], [0.032, 0.030, 0.026, 0.010], (0, 1, 0))
            b, _ = blade(Q, [(-0.055, -0.03, 0.40), (-0.130, -0.02, 0.50), (-0.120, -0.01, 0.61), (-0.030, 0.0, 0.700)], [0.054, 0.058, 0.048, 0.014], [0.030, 0.028, 0.024, 0.010], (0, 1, 0))
            return np.minimum(np.minimum(a, b), np.minimum(disc(Q, (0.095, -0.03, 0.405), Y, 0.042, 0.070, 0.01), disc(Q, (-0.055, -0.03, 0.405), Y, 0.040, 0.066, 0.01)))
        return [piece("metal_frame", up, 1000, 0.009), piece("paint_body", mitt, 900, 0.009), piece("steel_claw", pinch, 1500, 0.008), piece("dark_trim", lambda Q: hoop(Q, (0.02, -0.03, 0.225), Z, 0.075, 0.022, 0.026), 300, 0.009)]
    both(t, "arm", (0.48, 1.0, 0.05), lambda: arm(1), "body")

    def leg():
        def rod(Q):
            d = chain(Q, [(0, 0, 0), (0.015, -0.13, 0.095), (0.015, -0.255, 0.125)], [0.095, 0.070, 0.062], 0.03)
            low = chain(Q, [(0.015, -0.255, 0.125), (0.015, -0.42, 0.015), (0.015, -0.55, 0.01)], [0.050, 0.046, 0.060], 0.02)
            return np.minimum(d, low)

        def guard(Q):
            knee = smax(ell(Q, (0.015, -0.245, 0.150), (0.088, 0.105, 0.075)), -ball(Q, (0.015, -0.255, 0.11), 0.070), 0.01)
            shin, _ = blade(Q, [(0.015, -0.335, 0.140), (0.015, -0.42, 0.095), (0.015, -0.515, 0.075)], [0.070, 0.066, 0.045], [0.030, 0.028, 0.022], X)
            return np.minimum(knee, shin)

        def boot(Q):
            d = smin(ell(Q, (0.015, -0.585, 0.075), (0.130, 0.070, 0.185)), ball(Q, (0.015, -0.555, -0.03), 0.090), 0.05)
            return smax(d, -(Q[:, 1] + 0.648), 0.012)

        def toes(Q):
            d = np.min(np.stack([cap(Q, (0.015 + 0.075 * k, -0.590, 0.190), (0.015 + 0.095 * k, -0.622, 0.300), 0.042, 0.022) for k in (-1, 0, 1)]), axis=0)
            return smax(np.minimum(d, disc(Q, (0.015, -0.255, 0.125), X, 0.052, 0.086, 0.01)), -(Q[:, 1] + 0.648), 0.006)
        return [piece("metal_frame", rod, 900, 0.009), piece("paint_body", guard, 800, 0.009), piece("dark_trim", boot, 700, 0.010), piece("steel_claw", toes, 700, 0.009)]
    both(t, "leg", (0.25, 0.65, 0), leg)
    t.save(OUT, PREV, view=((0, 0.85, 0), 3.6, -32))

if want("hornet"):
    # A wasp that is also a drone: a striped abdomen, a big compound lens, mandibles, ducted wings and a sting that shoots
    t = Thing("enemy_hornet")
    span((-1.05, -0.60, -0.95), (1.05, 0.60, 0.75))
    AB = [(0, 0.02, -0.16), (0, -0.01, -0.36), (0, -0.09, -0.56), (0, -0.23, -0.72), (0, -0.35, -0.79)]
    AR = [0.225, 0.262, 0.215, 0.125, 0.045]

    def thorax(Q):
        d = smin(ell(Q, (0, 0.03, 0.10), (0.330, 0.285, 0.330)), ell(Q, (0, 0.13, -0.05), (0.200, 0.190, 0.240)), 0.08)
        d = groove(groove(d, Q[:, 2] - 0.02, 0.007, 0.010), np.abs(Q[:, 0]) - 0.125, 0.005, 0.007)
        fin, _ = blade(Q, [(0, 0.24, 0.04), (0, 0.38, -0.10), (0, 0.45, -0.28)], [0.11, 0.085, 0.012], [0.026, 0.020, 0.008], (0, 0.5, 1))
        return smin(d, fin, 0.04)

    def abdomen(Q):
        d = chain(Q, AB, AR, 0.06)
        u = np.linalg.norm(Q - V(0, 0.02, -0.16), axis=1)
        return d + 0.016 * np.abs(np.sin(u * 21.0)) ** 0.5 - 0.010

    def bands(Q):
        u = np.linalg.norm(Q - V(0, 0.02, -0.16), axis=1)
        return smax(abdomen(Q) - 0.006, np.min(np.abs(np.stack([u - k for k in (0.20, 0.36, 0.52)])), axis=0) - 0.036, 0.006)

    def iron(Q):
        m = sym(Q)
        ring_ = hoop(Q, (0, 0.02, 0.37), Z, 0.170, 0.036, 0.050)
        gun = np.minimum(lathe([(0.02, 0.070), (0.16, 0.082), (0.24, 0.052), (0.50, 0.046), (0.535, 0.066), (0.590, 0.060)], -0.285)(Q), hoop(Q, (0, -0.285, 0.33), Z, 0.054, 0.014, 0.018))
        gun = smax(gun, -cap(Q, (0, -0.285, 0.52), (0, -0.285, 0.70), 0.036), 0.006)
        strut = chain(m, [(0.24, 0.09, 0.02), (0.36, 0.15, 0.0), (0.64, 0.14, 0.0)], [0.062, 0.040, 0.050], 0.02)
        duct = np.maximum(np.abs(np.hypot(m[:, 0] - 0.64, m[:, 2]) - 0.300) - 0.018, np.abs(m[:, 1] - 0.14) - 0.052) - 0.008
        spokes = np.min(np.stack([cap(m, (0.64 + 0.30 * math.cos(a), 0.085, 0.30 * math.sin(a)), (0.64, 0.085, 0), 0.013) for a in (0.6, 2.6, 4.7)]), axis=0)
        return np.min(np.stack([ring_, gun, strut, duct, spokes, studs([(0.235, 0.205, 0.17), (0.285, -0.02, 0.235)], 0.018)(Q)]), axis=0)

    def jaws(Q):
        m = sym(Q)
        j, _ = blade(m, [(0.105, -0.135, 0.36), (0.150, -0.185, 0.48), (0.095, -0.200, 0.585), (0.025, -0.190, 0.625)], [0.040, 0.038, 0.028, 0.008], [0.026, 0.022, 0.016, 0.007], (0, 1, 0.2))
        legs = chain(m, [(0.17, -0.18, 0.0), (0.27, -0.27, 0.02), (0.235, -0.42, 0.06), (0.17, -0.52, 0.12)], [0.028, 0.025, 0.019, 0.006], 0.01)
        legs = np.minimum(legs, chain(m, [(0.15, -0.17, -0.12), (0.25, -0.25, -0.17), (0.22, -0.39, -0.20), (0.16, -0.49, -0.16)], [0.026, 0.023, 0.017, 0.006], 0.01))
        sting = cap(Q, (0, -0.33, -0.78), (0, -0.50, -0.86), 0.032, 0.004)
        return np.minimum(np.minimum(j, legs), sting)

    def rims(Q):
        m = sym(Q)
        lip = np.minimum(hoop(m, (0.64, 0.190, 0), Y, 0.305, 0.020), hoop(m, (0.64, 0.092, 0), Y, 0.305, 0.016))
        brow, _ = blade(m, [(0.015, 0.150, 0.405), (0.10, 0.205, 0.385), (0.205, 0.235, 0.300)], [0.040, 0.046, 0.022], [0.022, 0.022, 0.016], (0, 1, 0.4))
        return np.minimum(lip, brow)
    t.part("body", (0, 0.4, 0), [piece("paint_body", thorax, 2200, 0.011), piece("paint_body", abdomen, 1700, 0.011), piece("dark_trim", bands, 1400, 0.009), piece("metal_frame", iron, 4200, 0.0095), piece("steel_claw", jaws, 1700, 0.0075), piece("paint_body", rims, 2200, 0.0085),
                                 piece("dark_trim", lambda Q: np.minimum(ell(Q, (0, 0.02, 0.345), (0.165, 0.165, 0.07)), chain(sym(Q), [(0.055, 0.26, 0.28), (0.11, 0.40, 0.36), (0.16, 0.46, 0.50)], [0.014, 0.011, 0.016], 0.01)), 600, 0.0085)])
    t.part("eye", (0, 0.42, 0.42), [el("glow_eye", (0, 0, 0), (0.13, 0.13, 0.08), 22, 14)], "body")
    for s, n in ((1, "rotor_r"), (-1, "rotor_l")):
        def fan(Q):
            d = np.minimum(disc(Q, (0, 0, 0), Y, 0.050, 0.045, 0.012), ell(Q, (0, 0.045, 0), (0.042, 0.035, 0.042)))
            for k in range(4):
                a = k * math.pi / 2
                c, s_ = math.cos(a), math.sin(a)
                b, _ = blade(Q, [(0.03 * c, 0, 0.03 * s_), (0.14 * c, 0, 0.14 * s_), (0.265 * c, 0, 0.265 * s_)], [0.026, 0.050, 0.036], [0.010, 0.009, 0.007], (-s_ * 0.9, 0.36, c * 0.9))
                d = np.minimum(d, b)
            return d
        t.part(n, (0.64 * s, 0.54, 0), [piece("steel_claw", fan, 900, 0.007)], "body")
    t.save(OUT, PREV, view=((0, 0.35, 0), 2.6, -35))

if want("bruiser"):
    # An angry dockside boiler: hunched, all shoulders, with an underbite and fists like anvils
    t = Thing("enemy_bruiser")
    span((-1.35, -0.95, -1.05), (1.35, 1.75, 1.05))

    def armour(Q):
        m = sym(Q)
        d = smin(box(Q, (0, 0.30, -0.06), (0.76, 0.44, 0.50), 0.24), ell(Q, (0, 0.52, -0.22), (0.92, 0.42, 0.52)), 0.18)
        pec = box(m, (0.38, 0.40, 0.40), (0.31, 0.23, 0.15), 0.10, [V(0.98, 0.18, 0), V(-0.18, 0.98, 0), Z])
        d = smin(d, pec, 0.05)
        d = smin(d, box(Q, (0, -0.12, 0.02), (0.60, 0.26, 0.46), 0.18), 0.12)
        d = groove(groove(d, Q[:, 1] - 0.10, 0.014, 0.022), np.abs(Q[:, 0]) - 0.62, 0.012, 0.018)
        d = smax(d, -box(Q, (0, -0.10, 0.50), (0.40, 0.17, 0.16), 0.07), 0.03)
        skull = smin(box(Q, (0, 0.98, 0.16), (0.30, 0.20, 0.29), 0.13), box(Q, (0, 1.12, 0.05), (0.07, 0.13, 0.30), 0.05), 0.05)
        return np.minimum(d, smax(skull, -box(Q, (0, 0.965, 0.44), (0.265, 0.065, 0.12), 0.03), 0.02))

    def iron(Q):
        m = sym(Q)
        jaw = smax(np.abs(box(Q, (0, 0.72, 0.24), (0.36, 0.20, 0.36), 0.13)) - 0.035, Q[:, 1] - 0.80, 0.02)
        jaw = smax(jaw, 0.02 - Q[:, 2], 0.03)
        hinge = disc(m, (0.36, 0.80, 0.10), X, 0.105, 0.055, 0.02)
        brow, _ = blade(m, [(0.02, 1.035, 0.46), (0.17, 1.075, 0.45), (0.35, 1.165, 0.33)], [0.052, 0.062, 0.035], [0.034, 0.034, 0.022], (0, 1, 0.4))
        belt_ = box(Q, (0, -0.42, 0.0), (0.56, 0.17, 0.44), 0.13)
        rim = smax(box(Q, (0, -0.10, 0.44), (0.47, 0.235, 0.09), 0.07), -box(Q, (0, -0.10, 0.5), (0.385, 0.155, 0.3), 0.06), 0.02)
        sockets = hoop(m, (0.93, 0.32, 0.0), X, 0.31, 0.075, 0.09)
        rv = studs([(0.60, 0.50, 0.50), (0.60, 0.28, 0.51), (0.20, 0.52, 0.55), (0.42, -0.10, 0.535), (0.42, 0.06, 0.53), (0.42, -0.26, 0.53)], 0.036)(Q)
        return np.min(np.stack([jaw, hinge, brow, belt_, rim, sockets, rv]), axis=0)

    def dark(Q):
        m = sym(Q)
        inner = np.minimum(box(Q, (0, -0.10, 0.36), (0.40, 0.17, 0.05), 0.02), box(Q, (0, 0.95, 0.36), (0.26, 0.10, 0.05), 0.03))
        stacks = np.full(len(Q), 1e9)
        for x, h in ((0.0, 1.62), (0.40, 1.45)):
            p = smax(cap(m, (x, 0.45, -0.66), (x * 1.08, h, -0.80), 0.115, 0.095), -cap(m, (x * 1.06, h - 0.22, -0.785), (x * 1.1, h + 0.3, -0.825), 0.066), 0.015)
            p = smax(p, Q[:, 1] - h, 0.012)
            stacks = np.minimum(np.minimum(stacks, p), np.min(np.stack([hoop(m, (x * (1 + 0.08 * k), y, -0.66 - 0.12 * k), (0, 1, -0.1), 0.115, 0.024) for y, k in ((h - 0.04, 1.0), (0.85, 0.35))]), axis=0))
        hose = chain(m, [(0.46, -0.20, 0.46), (0.68, -0.30, 0.40), (0.76, -0.05, 0.20), (0.72, 0.10, 0.05)], [0.045] * 4, 0.03)
        return np.min(np.stack([inner, stacks, hose]), axis=0)

    def teeth(Q):
        m = sym(Q)
        d = np.min(np.stack([cap(m, (x, 0.78, 0.575 - 0.12 * x), (x, 0.78 + h, 0.585 - 0.12 * x), 0.040, 0.012) for x, h in ((0.075, 0.09), (0.165, 0.10))] + [cap(m, (0.285, 0.76, 0.53), (0.30, 1.00, 0.55), 0.055, 0.010)]), axis=0)
        return np.minimum(d, np.minimum(cap(m, (0.72, 0.86, 0.02), (0.80, 1.10, 0.04), 0.075, 0.008), cap(m, (0.92, 0.80, -0.1), (1.04, 1.00, -0.1), 0.065, 0.008)))
    t.part("body", (0, 1.6, 0), [piece("paint_red", armour, 5200, 0.032, 0.14), piece("metal_frame", iron, 4600, 0.027, 0.12), piece("dark_trim", dark, 2600, 0.026, 0.12), piece("steel_claw", teeth, 1100, 0.018, 0.08),
                                 piece("glow_vent", lambda Q: np.min(np.stack([box(Q, (x, -0.10, 0.425), (0.034, 0.130, 0.03), 0.02) for x in (-0.28, -0.14, 0.0, 0.14, 0.28)]), axis=0), 400, 0.02, 0.07)])
    t.part("eye", (0, 2.565, 0.43), [bx("glow_eye", (0, 0, -0.02), (0.46, 0.085, 0.05), 0.5)], "body")

    def limb():
        span((-0.65, -1.85, -0.65), (0.80, 0.65, 0.75))

        def red(Q):
            sh = smax(smin(ell(Q, (0.10, 0.12, 0), (0.50, 0.42, 0.50)), ell(Q, (0.18, -0.06, 0), (0.44, 0.34, 0.46)), 0.05), -0.20 - Q[:, 1], 0.05)
            sh = groove(sh, Q[:, 0] - 0.16, 0.014, 0.022)
            fo = smin(box(Q, (0.06, -0.84, 0.03), (0.27, 0.32, 0.28), 0.14), box(Q, (0.06, -1.02, 0.03), (0.31, 0.12, 0.32), 0.09), 0.08)
            return np.minimum(sh, groove(fo, Q[:, 1] + 0.80, 0.013, 0.02))

        def met(Q):
            up = np.minimum(cap(Q, (0.02, -0.05, 0), (0.04, -0.62, 0.02), 0.17), np.minimum(cap(Q, (-0.02, -0.2, 0.19), (0.02, -0.62, 0.20), 0.055), cap(Q, (-0.02, -0.2, -0.19), (0.02, -0.62, -0.17), 0.055)))
            elb = disc(Q, (0.05, -0.56, 0.02), X, 0.20, 0.30, 0.04)
            cuffs = np.minimum(hoop(Q, (0.06, -1.14, 0.03), Y, 0.27, 0.065, 0.07), hoop(Q, (0.05, -0.24, 0), Y, 0.22, 0.05, 0.07))
            pist = np.minimum(cap(Q, (0.42, -0.66, 0.03), (0.43, -1.10, 0.05), 0.075), cap(Q, (0.42, -0.4, 0.03), (0.42, -0.8, 0.03), 0.04))
            spikes = np.min(np.stack([cap(Q, (0.30 + 0.16 * k, 0.46 - 0.12 * k, z), (0.40 + 0.22 * k, 0.66 - 0.12 * k, z * 1.1), 0.062, 0.008) for k in (0, 1) for z in (-0.20, 0.20)]), axis=0)
            return np.min(np.stack([up, elb, cuffs, pist, spikes, studs([(0.10, 0.16, 0.50), (0.32, 0.05, 0.43), (0.06, -0.72, 0.31), (0.06, -0.98, 0.35)], 0.032)(Q)]), axis=0)

        def fist(Q):
            d = box(Q, (0.05, -1.38, 0.04), (0.30, 0.22, 0.29), 0.10)
            for k in range(4):
                x = -0.19 + 0.16 * k
                d = smin(d, np.minimum(box(Q, (x, -1.36, 0.36), (0.074, 0.125, 0.10), 0.045), box(Q, (x, -1.55, 0.27), (0.072, 0.11, 0.13), 0.045)), 0.015)
            return smin(d, chain(Q, [(-0.26, -1.25, 0.10), (-0.34, -1.40, 0.28), (-0.20, -1.50, 0.42)], [0.095, 0.085, 0.075], 0.03), 0.02)
        return [piece("paint_red", red, 2200, 0.028, 0.12), piece("metal_frame", met, 2200, 0.026, 0.11), piece("dark_trim", fist, 1700, 0.024, 0.11), piece("steel_claw", lambda Q: np.min(np.stack([ell(Q, (-0.19 + 0.16 * k, -1.30, 0.45), (0.066, 0.060, 0.050)) for k in range(4)]), axis=0), 500, 0.018, 0.07)]
    both(t, "arm", (1.0, 1.9, 0), limb, "body")

    def leg_():
        span((-0.55, -1.25, -0.60), (0.60, 0.40, 0.85))

        def met(Q):
            hip = np.minimum(ball(Q, (0, 0, 0), 0.235), cap(Q, (0, 0, 0), (0.01, -0.62, 0.02), 0.165))
            foot = smin(box(Q, (0.01, -0.99, 0.06), (0.29, 0.10, 0.36), 0.07), ell(Q, (0.01, -0.88, 0.0), (0.24, 0.16, 0.26)), 0.08)
            return np.min(np.stack([hip, smax(foot, -1.09 - Q[:, 1], 0.015), hoop(Q, (0.01, -0.80, 0.02), Y, 0.205, 0.05), disc(Q, (0.02, -0.36, 0.05), X, 0.175, 0.285, 0.04)]), axis=0)

        def red(Q):
            shin = box(Q, (0.02, -0.60, 0.05), (0.25, 0.22, 0.25), 0.11)
            knee = ell(Q, (0.02, -0.36, 0.25), (0.20, 0.17, 0.12))
            return np.minimum(np.minimum(groove(shin, Q[:, 1] + 0.62, 0.012, 0.02), knee), box(Q, (0.03, -0.12, 0.06), (0.245, 0.14, 0.235), 0.10))
        return [piece("metal_frame", met, 1700, 0.028, 0.12), piece("paint_red", red, 1200, 0.028, 0.12), piece("steel_claw", lambda Q: np.min(np.stack([cap(Q, (0.01 + 0.19 * k, -0.99, 0.36), (0.01 + 0.22 * k, -1.04, 0.60), 0.092, 0.030) for k in (-1, 0, 1)]), axis=0), 500, 0.022, 0.08)]
    both(t, "leg", (0.45, 1.1, 0), leg_)
    t.save(OUT, PREV, distance=0.6, view=((0, 1.35, 0), 6.4, -30))

if want("golem"):
    # A Builder foundry-hand: fitted stone blocks strapped together with brass round a lit furnace
    t = Thing("enemy_golem")
    span((-1.2, -0.95, -0.95), (1.2, 2.15, 1.05))

    def chip(Q, k=0.030, f=2.6):
        return k * grain(Q, f) + 0.5 * k * grain(Q + 5.0, f * 2.7)

    def seams(Q, d, h, deep, seed=0.0):
        row = np.floor(Q[:, 1] / h)
        d = d + deep * np.exp(-((Q[:, 1] / h - np.round(Q[:, 1] / h)) / 0.05) ** 2)
        a = (Q[:, 0] + Q[:, 2] * 0.8 + (row * 0.63 + seed) * h) / (h * 1.6)
        return d + deep * np.exp(-((a - np.round(a)) / 0.032) ** 2)

    def stone(Q):
        m = sym(Q)
        d = smin(box(Q, (0, 0.42, -0.02), (0.86, 0.46, 0.56), 0.20), ell(Q, (0, 0.66, -0.20), (0.90, 0.42, 0.55)), 0.12)
        d = smin(d, box(Q, (0, -0.40, 0), (0.54, 0.30, 0.44), 0.13), 0.12)
        d = seams(Q, d, 0.36, 0.034)
        d = smax(d, -disc(Q, (0, 0.30, 0.62), Z, 0.265, 0.16, 0.04), 0.03)
        head = smin(box(Q, (0.02, 1.18, 0.10), (0.42, 0.32, 0.40), 0.14), box(Q, (0.02, 0.92, 0.22), (0.34, 0.14, 0.34), 0.08), 0.05)
        brow = box(sym(Q - V(0.02, 0, 0)), (0.20, 1.31, 0.49), (0.22, 0.07, 0.10), 0.04, [V(0.97, 0.22, 0), V(-0.22, 0.97, 0), Z])
        head = smin(head, np.minimum(brow, box(Q, (0.02, 1.13, 0.53), (0.065, 0.13, 0.07), 0.03)), 0.03)
        head = smax(head, -box(Q, (0.03, 1.18, 0.54), (0.30, 0.06, 0.12), 0.02), 0.02)
        head = groove(head, np.where(Q[:, 1] < 1.05, np.abs(Q[:, 1] - 0.95), 9.0), 0.014, 0.03)
        crag = np.min(np.stack([cap(m, (0.58, 0.85, -0.30 + 0.28 * k), (0.72, 1.18 - 0.10 * k, -0.36 + 0.30 * k), 0.15, 0.03) for k in (0, 1)]), axis=0)
        return np.min(np.stack([d, head, crag]), axis=0) + chip(Q)

    def brass(Q):
        m = sym(Q)
        q = np.stack([Q[:, 0] / 1.22, Q[:, 2]], axis=1)
        r = (np.abs(q[:, 0]) ** 4 + np.abs(q[:, 1]) ** 4) ** 0.25
        belt_ = np.sqrt((r - 0.465) ** 2 + ((Q[:, 1] + 0.14) / 1.7) ** 2) - 0.062
        door = np.minimum(hoop(Q, (0, 0.30, 0.575), Z, 0.305, 0.062, 0.075), np.min(np.stack([cap(Q, (0.31 * math.cos(a), 0.30 + 0.31 * math.sin(a), 0.60), (0.43 * math.cos(a), 0.30 + 0.43 * math.sin(a), 0.585), 0.050, 0.035) for a in np.linspace(0, 2 * math.pi, 9)[:-1] + 0.39]), axis=0))
        band = smax(np.abs(box(Q, (0.02, 1.18, 0.10), (0.42, 0.32, 0.40), 0.14)) - 0.038, np.abs(Q[:, 1] - 1.42) - 0.055, 0.015)
        crest, _ = blade(Q, [(0.02, 1.44, 0.52), (0.02, 1.80, 0.28), (0.02, 1.78, -0.25)], [0.12, 0.16, 0.05], [0.045, 0.040, 0.02], (0, 1, 0.3))
        strap = chain(m, [(0.30, 0.52, 0.56), (0.52, 0.80, 0.44), (0.64, 0.98, 0.10)], [0.050, 0.055, 0.050], 0.02)
        ear = disc(m, (0.44, 1.16, 0.08), X, 0.13, 0.05, 0.02)
        return np.min(np.stack([belt_, door, band, crest, strap, ear]), axis=0)
    t.part("body", (0, 1.6, 0), [piece("stone_block", stone, 6500, 0.034, 0.16), piece("brass_band", brass, 4200, 0.024, 0.12), piece("dark_trim", lambda Q: np.minimum(disc(Q, (0, 0.30, 0.46), Z, 0.27, 0.04, 0.01), box(Q, (0.03, 1.18, 0.44), (0.30, 0.07, 0.03), 0.01)), 200, 0.035, 0.12)])
    t.part("eye", (0.03, 2.78, 0.49), [bx("glow_core", (x, 0, 0), (0.17, 0.085, 0.05), 0.5) for x in (-0.16, 0.16)], "body")
    t.part("heart", (0, 1.9, 0.56), [el("glow_core", (0, 0, 0), (0.24, 0.24, 0.10), 20, 12)] + [bx("dark_trim", (x, 0, 0.09), (0.035, 0.44, 0.035), 0.4) for x in (-0.11, 0, 0.11)], "body")

    def limb():
        span((-0.65, -2.15, -0.65), (0.75, 0.65, 0.80))

        def rock_(Q):
            sh = seams(Q, smin(ell(Q, (0.06, 0.04, 0), (0.44, 0.43, 0.44)), box(Q, (0.10, 0.10, 0), (0.34, 0.28, 0.36), 0.12), 0.1), 0.34, 0.026)
            up = box(Q, (0.03, -0.60, 0.0), (0.21, 0.32, 0.22), 0.08)
            fo = seams(Q, box(Q, (0.03, -1.28, 0.05), (0.33, 0.30, 0.34), 0.12), 0.30, 0.026, 0.3)
            hand = box(Q, (0.03, -1.66, 0.08), (0.34, 0.18, 0.32), 0.10)
            for k in range(3):
                hand = smin(hand, np.minimum(box(Q, (-0.20 + k * 0.23, -1.66, 0.42), (0.10, 0.15, 0.11), 0.05), box(Q, (-0.20 + k * 0.23, -1.86, 0.32), (0.10, 0.11, 0.15), 0.05)), 0.02)
            hand = smin(hand, box(Q, (-0.38, -1.66, 0.22), (0.09, 0.19, 0.12), 0.05), 0.03)
            return np.min(np.stack([sh, up, fo, hand]), axis=0) + chip(Q, 0.022, 3.4)
        return [piece("stone_block", rock_, 3600, 0.032, 0.14), piece("brass_band", lambda Q: np.min(np.stack([disc(Q, (0.03, -0.92, 0.02), X, 0.20, 0.31, 0.04), hoop(Q, (0.03, -1.52, 0.06), Y, 0.36, 0.055, 0.075), hoop(Q, (0.03, -0.36, 0), Y, 0.23, 0.05, 0.07), cap(Q, (0.44, 0.10, 0), (0.58, 0.22, 0), 0.085, 0.02)] + [ell(Q, (-0.20 + k * 0.23, -1.56, 0.51), (0.085, 0.07, 0.055)) for k in range(3)]), axis=0), 1700, 0.024, 0.1)]
    both(t, "arm", (1.1, 2.15, 0), limb, "body")

    def leg_():
        span((-0.60, -1.30, -0.60), (0.60, 0.35, 0.80))

        def rock_(Q):
            th_ = box(Q, (0, -0.14, 0), (0.27, 0.27, 0.28), 0.10)
            sh = seams(Q, box(Q, (0, -0.66, 0.02), (0.29, 0.24, 0.29), 0.10), 0.26, 0.024)
            ft = np.min(np.stack([box(Q, (0, -0.97, 0.0), (0.32, 0.12, 0.34), 0.08)] + [box(Q, (0.21 * k, -0.99, 0.36), (0.095, 0.10, 0.17), 0.05) for k in (-1, 0, 1)]), axis=0)
            return smax(np.min(np.stack([th_, sh, ft]), axis=0) + chip(Q, 0.022, 3.4), -1.09 - Q[:, 1], 0.015)
        return [piece("stone_block", rock_, 2200, 0.032, 0.14), piece("brass_band", lambda Q: np.minimum(hoop(Q, (0, -0.41, 0.0), Y, 0.265, 0.055, 0.07), ell(Q, (0, -0.42, 0.29), (0.15, 0.15, 0.09))), 800, 0.026, 0.1)]
    both(t, "leg", (0.5, 1.1, 0), leg_)
    t.save(OUT, PREV, distance=0.6, view=((0, 1.5, 0), 7.0, -30))

if want("magmite"):
    t = Thing("enemy_magmite")
    b = [el("glow_magma", (0, 0.05, -0.05), (0.72, 0.5, 0.86), 26, 16), el("basalt_shell", (0, -0.12, -0.05), (0.76, 0.42, 0.9), 30, 18, 0.35, 3.0)]
    for i, (a, e, s) in enumerate([(0, 1.3, 0.5), (0.0, 0.75, 0.44), (1.1, 0.72, 0.42), (-1.1, 0.72, 0.42), (2.1, 0.7, 0.44), (-2.1, 0.7, 0.44), (3.14, 0.7, 0.46), (0.6, 0.25, 0.4), (-0.6, 0.25, 0.4), (1.6, 0.25, 0.42), (-1.6, 0.25, 0.42), (2.6, 0.25, 0.42), (-2.6, 0.25, 0.42)]):
        c = (math.sin(a) * math.cos(e) * 0.72, 0.1 + math.sin(e) * 0.52, math.cos(a) * math.cos(e) * 0.88 - 0.05)
        b.append(el("basalt_shell", c, (s * 0.62, s * 0.4, s * 0.62), 9, 7, 0.5, 4.0, (math.degrees(math.cos(a) * (1.57 - e)) * 0.8, 0, -math.degrees(math.sin(a) * (1.57 - e)) * 0.8), i * 3.0))
    t.part("body", (0, 0.8, 0), b)
    t.part("head", (0, 0.9, 0.85), [el("basalt_shell", (0, 0.08, 0.04), (0.46, 0.3, 0.42), 22, 14, 0.3, 4.0), el("basalt_shell", (0, -0.2, 0.08), (0.36, 0.12, 0.36), 18, 10, 0.3, 4.0, (12, 0, 0))]
           + [tb("bone_tooth", [(x, -0.08, 0.38 - abs(x) * 0.3), (x, -0.17, 0.41 - abs(x) * 0.3)], [0.035, 0.004], 6) for x in (-0.22, -0.08, 0.08, 0.22)]
           + [tb("basalt_shell", [(0.22 * s, 0.28, -0.02), (0.36 * s, 0.46, -0.05), (0.36 * s, 0.6, 0.08)], [0.1, 0.06, 0.01], 8) for s in (1, -1)], "body")
    t.part("maw", (0, 0.79, 1.02), [el("glow_magma", (0, 0, 0), (0.33, 0.08, 0.25), 16, 8)], "head")
    t.part("eye", (0, 1.04, 1.23), [el("glow_boreye", (0.16 * s, 0, 0), (0.07, 0.045, 0.05), 12, 8) for s in (1, -1)], "head")
    limb = lambda: [el("basalt_shell", (0, 0, 0), (0.2, 0.22, 0.2), 14, 10, 0.3, 5.0), tb("glow_magma", [(0.02, -0.1, 0), (0.05, -0.4, 0.02)], [0.09, 0.08], 10), el("basalt_shell", (0.05, -0.32, 0.0), (0.16, 0.2, 0.17), 14, 10, 0.4, 5.0, seed=2.0),
                    el("basalt_shell", (0.05, -0.62, 0.08), (0.2, 0.13, 0.25), 16, 10, 0.3, 5.0, seed=5.0)] + [tb("bone_tooth", [(0.05 + x, -0.64, 0.26), (0.05 + x, -0.7, 0.4)], [0.045, 0.006], 6) for x in (-0.1, 0, 0.1)]  # noqa: E731
    both(t, "arm", (0.75, 0.75, 0.45), limb, "body")
    both(t, "leg", (0.6, 0.72, -0.5), limb)
    t.save(OUT, PREV, view=((0, 0.75, 0), 4.6, -32))

if want("rimeback"):
    t = Thing("enemy_rimeback")

    def shag(c, r, sd=0.0, n=(30, 20)):
        v, f = ellipsoid(Vector(), (r[0], r[2], r[1]), *n)
        out = []
        for p in v:
            d = Vector((p.x / r[0], p.y / r[2], p.z / r[1]))
            k = noise.noise(Vector((p.x * 5, p.y * 5, p.z * 1.6 + sd))) * 0.13 + noise.noise(p * 11 + Vector((sd, 0, 0))) * 0.05
            q = p * (1 + k)
            q.z -= max(0.0, 0.25 - abs(d.z + 0.45)) * (0.5 + noise.noise(Vector((p.x * 9, p.y * 9, sd)))) * r[1] * 0.9   # shaggy skirt of fur
            out.append(q + G(*c))
        return out, f, "fur_coat"
    b = [shag((0, 0.08, -0.25), (0.8, 0.7, 1.0), 1.0), shag((0, 0.32, 0.45), (0.92, 0.72, 0.72), 5.0), shag((0, 0.12, 0.95), (0.55, 0.5, 0.4), 9.0, (22, 14)), el("fur_coat", (0, 0.05, -1.22), (0.14, 0.3, 0.12), 12, 8, 0.4, 6.0, (30, 0, 0))]
    for k in range(6):
        z = 0.65 - k * 0.32
        h = 0.62 - abs(k - 1.6) * 0.1
        for dx, m in ((0, 1.0), (0.24, 0.6), (-0.24, 0.6)):
            b.append(tb("glow_ice", [(dx, 0.62 + (0.2 if k < 3 else 0.02) - abs(dx) * 0.4, z), (dx * 1.7, 0.72 + h * m + (0.2 if k < 3 else 0.02), z - 0.24)], [0.15 * m, 0.008], 6, 0.8))
    t.part("body", (0, 1.15, 0), b)
    h = [el("skin_face", (0, -0.05, 0.12), (0.32, 0.3, 0.36), 22, 16), el("skin_face", (0, -0.2, 0.42), (0.24, 0.17, 0.24), 20, 12), el("horn_dark", (0, -0.12, 0.62), (0.12, 0.08, 0.06), 12, 8), shag((0, 0.16, -0.02), (0.42, 0.3, 0.34), 3.0, (20, 14)),
         tb("fur_coat", [(0, -0.34, 0.34), (0, -0.52, 0.36), (0, -0.7, 0.3)], [0.14, 0.12, 0.02], 10)]
    for s in (1, -1):
        h += [tb("horn_dark", [(0.26 * s, 0.12, 0.05), (0.52 * s, 0.14, 0.08), (0.68 * s, 0.32, 0.22), (0.6 * s, 0.52, 0.36)], [0.13, 0.115, 0.075, 0.01], 12), tb("bone_tooth", [(0.13 * s, -0.28, 0.55), (0.17 * s, -0.24, 0.68), (0.18 * s, -0.1, 0.74)], [0.04, 0.032, 0.005], 8),
              tb("horn_dark", [(0.05 * s, 0.1, 0.43), (0.24 * s, 0.17, 0.36)], [0.045, 0.03], 8)]
    t.part("head", (0, 1.3, 1.15), h, "body")
    t.part("eye", (0, 1.34, 1.53), [el("glow_iceeye", (0.14 * s, 0, 0), (0.05, 0.035, 0.03), 12, 8) for s in (1, -1)], "head")
    foot = lambda y, z: [el("horn_dark", (0, y, z), (0.2, 0.12, 0.26), 18, 10)] + [tb("bone_tooth", [(x, y, z + 0.2), (x, y - 0.06, z + 0.34)], [0.045, 0.006], 6) for x in (-0.11, 0, 0.11)]  # noqa: E731
    both(t, "arm", (0.55, 0.9, 0.65), lambda: [shag((0, -0.2, 0), (0.27, 0.46, 0.29), 2.0, (18, 14)), shag((0, -0.6, 0.02), (0.22, 0.34, 0.24), 6.0, (18, 14))] + foot(-0.88, 0.08), "body")
    both(t, "leg", (0.5, 1.0, -0.55), lambda: [shag((0, -0.2, 0), (0.3, 0.46, 0.38), 4.0, (18, 14)), shag((0, -0.62, -0.02), (0.21, 0.34, 0.23), 8.0, (18, 14))] + foot(-0.95, 0.06))
    t.save(OUT, PREV, distance=0.5, view=((0, 1.1, 0.1), 5.8, -38))

if want("duskhound"):
    t = Thing("enemy_duskhound")
    spine = [(0, 0.22, 0.62), (0, 0.16, 0.4), (0, 0.06, 0.1), (0, 0.02, -0.25), (0, 0.06, -0.55), (0, 0.08, -0.72)]
    b = [tb("scales_hide", spine, [0.2, 0.33, 0.33, 0.25, 0.27, 0.12], 24, 1.15, (0, 1, 0)), el("skin_belly", (0, -0.1, 0.22), (0.24, 0.2, 0.42), 20, 12), tb("scales_hide", [(0, 0.16, -0.68), (0, 0.32, -0.95), (0, 0.6, -1.1), (0, 0.86, -1.0)], [0.1, 0.075, 0.05, 0.008], 10)]
    for k, (z, y, r) in enumerate(((0.36, 0.15, 0.335), (0.12, 0.07, 0.335), (-0.12, 0.03, 0.29), (-0.36, 0.035, 0.262), (-0.56, 0.06, 0.262))):
        v, f, m = rg("glow_stripe", (0, y, z), (0, 0.12, 1), r * 1.02, 0.02, 36, 6, 1.6)
        keep = [q for q in f if sum(v[i].z for i in q) / 4 > y - 0.02]
        b.append((v, keep, m))
        b.append(tb("chitin_fin", [(0, y + r * 1.05, z + 0.1), (0, y + r * 1.05 + 0.17, z - 0.06)], [0.06, 0.005], 6, 0.35, (1, 0, 0)))
    t.part("body", (0, 0.8, 0), b)
    h = [el("scales_hide", (0, 0.02, 0.05), (0.2, 0.18, 0.26), 22, 14), tb("scales_hide", [(0, 0.0, 0.2), (0, -0.05, 0.42), (0, -0.08, 0.6)], [0.15, 0.1, 0.065], 16, 0.8, (0, 1, 0)), tb("skin_belly", [(0, -0.12, 0.12), (0, -0.17, 0.35), (0, -0.17, 0.54)], [0.1, 0.07, 0.04], 12, 0.6, (0, 1, 0)), el("horn_dark", (0, -0.045, 0.655), (0.045, 0.035, 0.03), 10, 6)]
    for s in (1, -1):
        h += [tb("scales_hide", [(0.12 * s, 0.13, 0.0), (0.2 * s, 0.36, -0.08), (0.22 * s, 0.56, -0.2)], [0.08, 0.06, 0.006], 10, 0.4, (0, 0, 1)), tb("scales_hide", [(0.15 * s, 0.05, -0.04), (0.3 * s, 0.12, -0.18), (0.36 * s, 0.14, -0.34)], [0.06, 0.045, 0.004], 8, 0.4, (0, 1, 0))]
        h += [tb("bone_tooth", [(0.05 * s, -0.11, z), (0.05 * s, -0.18, z + 0.01)], [0.016, 0.002], 5) for z in (0.36, 0.46, 0.55)]
    t.part("head", (0, 1.05, 0.8), h, "body")
    t.part("eye", (0, 1.11, 1.0), [el("glow_houndeye", (0.135 * s, 0, 0), (0.035, 0.03, 0.05), 12, 8) for s in (1, -1)], "head")
    paw = lambda y, z: [el("scales_hide", (0, y, z), (0.085, 0.05, 0.12), 14, 8)] + [tb("bone_tooth", [(x, y - 0.01, z + 0.09), (x, y - 0.03, z + 0.17)], [0.02, 0.003], 5) for x in (-0.05, 0, 0.05)]  # noqa: E731
    both(t, "arm", (0.28, 0.65, 0.4), lambda: [tb("scales_hide", [(-0.04, 0.1, 0), (0, -0.12, 0.02), (0, -0.3, -0.04), (0, -0.46, 0.0), (0, -0.6, 0.03)], [0.14, 0.11, 0.065, 0.05, 0.05], 12), rg("glow_stripe", (0, -0.36, -0.03), (0, 1, 0), 0.06, 0.012, 18, 5)] + paw(-0.61, 0.06), "body")
    both(t, "leg", (0.24, 0.75, -0.5), lambda: [tb("scales_hide", [(-0.02, 0.06, 0.02), (0.02, -0.14, 0.05), (0.02, -0.34, -0.02), (0.02, -0.46, -0.13), (0.02, -0.68, -0.03)], [0.16, 0.14, 0.075, 0.05, 0.045], 12), rg("glow_stripe", (0.02, -0.4, -0.08), (0, 1, 0.8), 0.062, 0.012, 18, 5)] + paw(-0.71, 0.03))
    t.save(OUT, PREV, view=((0, 0.75, 0.1), 3.9, -45))

if want("duneborer"):
    t = Thing("enemy_duneborer")
    b = []
    for k in range(5):
        r = 0.62 - k * 0.095
        b.append(tb("chitin_shell", [(0, 0.05 * k, 0.3 - 0.42 * k), (0, 0.05 * k, 0.12 - 0.42 * k), (0, 0.05 * k + 0.01, -0.16 - 0.42 * k)], [r * 0.93, r * 1.03, r * 0.8], 26, 0.9, (0, 1, 0)))
        b.append(rg("horn_dark", (0, 0.05 * k, 0.12 - 0.42 * k), (0, 0, 1), r * 0.98, 0.035, 30, 6))
        b.append(tb("chitin_fin", [(0, r * 0.85 + 0.05 * k, 0.16 - 0.42 * k), (0, r * 0.95 + 0.5 - k * 0.07, -0.2 - 0.42 * k)], [0.17 - k * 0.02, 0.01], 8, 0.35, (1, 0, 0)))
        for s in (1, -1):
            b.append(tb("chitin_fin", [(r * 0.85 * s, 0.1 + 0.05 * k, 0.1 - 0.42 * k), (r * 1.35 * s, 0.22 + 0.05 * k, -0.14 - 0.42 * k)], [0.09, 0.006], 7, 0.5, (0, 1, 0)))
    b.append(el("skin_soft", (0, -0.24, 0.05), (0.46, 0.34, 0.75), 24, 14))
    t.part("body", (0, 0.9, 0), b)
    h = [tb("chitin_shell", [(0, 0.04, -0.25), (0, 0.06, 0.05), (0, 0.05, 0.36), (0, 0.03, 0.5)], [0.5, 0.56, 0.52, 0.45], 30, 0.92, (0, 1, 0)), rg("skin_soft", (0, 0.03, 0.5), (0, 0, 1), 0.41, 0.075, 36), el("skin_maw", (0, 0.03, 0.46), (0.38, 0.35, 0.09), 24, 10)]
    for ring_, (n_, r_, L_, z_) in enumerate(((14, 0.37, 0.2, 0.52), (10, 0.24, 0.13, 0.5))):
        for i in range(n_):
            a = 2 * math.pi * i / n_ + ring_ * 0.2
            h.append(tb("bone_tooth", [(math.cos(a) * r_, 0.03 + math.sin(a) * r_ * 0.94, z_), (math.cos(a) * (r_ - 0.1), 0.03 + math.sin(a) * (r_ - 0.1), z_ + L_)], [0.05 - ring_ * 0.015, 0.004], 6))
    t.part("head", (0, 1.05, 0.55), h, "body")
    t.part("eye", (0, 1.44, 0.8), [el("glow_boreye", (x, -abs(x) * 0.5, -abs(x) * 0.1), (0.06, 0.05, 0.05), 12, 8) for x in (-0.3, -0.1, 0.1, 0.3)], "head")
    both(t, "arm", (0.5, 0.65, 0.4), lambda: [tb("chitin_shell", [(-0.04, 0.05, 0), (0.12, -0.1, 0.06), (0.16, -0.38, 0.2)], [0.16, 0.14, 0.1], 12), el("horn_dark", (0.16, -0.4, 0.21), (0.11, 0.11, 0.11), 12, 8), tb("horn_dark", [(0.16, -0.4, 0.2), (0.12, -0.6, 0.4), (0.04, -0.62, 0.66)], [0.09, 0.07, 0.006], 10, 0.5)], "body")
    t.save(OUT, PREV, view=((0, 0.9, 0), 5.0, -40))

if want("shield_bulwark"):
    t = Thing("shield_bulwark")

    def curve(p, k=0.32):
        return Vector((p.x, p.y + p.x * p.x * k, p.z))
    b = [bx("plates_shield", (0, 0, 0), (1.0, 1.62, 0.1), 0.18, n=10), bx("metal_frame", (0, 0, -0.03), (1.08, 1.7, 0.08), 0.16, n=10), bx("dark_trim", (0, 0.6, 0.05), (0.42, 0.2, 0.05), 0.4, n=5)]
    for k in range(2):
        b.append(bx("paint_body", (0, -0.42 + k * 0.86 - (0.1 if k else 0), 0.05), (0.98, 0.13, 0.05), 0.35, (0, 0, 16), 7))
    for s in (1, -1):
        b += [el("steel_claw", (0.42 * s, y, 0.055), (0.035, 0.035, 0.025), 10, 6) for y in (0.7, -0.7, 0.35, -0.35)]
        b.append(tb("rubber_hose", [(0.12 * s, 0.18, -0.06), (0.14 * s, 0.1, -0.15), (0.14 * s, -0.1, -0.15), (0.12 * s, -0.18, -0.06)], [0.022] * 4, 8))
    b.append(rg("metal_frame", (0, 0, 0.07), (0, 0, 1), 0.23, 0.045, 36))
    t.part("plate", (0, 0, 0), [([curve(p) for p in v], f, m) for v, f, m in b])
    t.part("ring", (0, 0, 0.1), [rg("glow_ring", (0, 0, 0), (0, 0, 1), 0.17, 0.03, 36), bx("glow_port", (0, 0.6, -0.02), (0.3, 0.1, 0.04), 0.5)])
    t.save(OUT, PREV, view=((0, 0, 0), 3.2, -30))
    t = Thing("shield_aegis")
    fr = [(0, 0.78), (0.3, 0.74), (0.42, 0.55), (0.44, 0), (0.36, -0.5), (0.0, -0.76), (-0.36, -0.5), (-0.44, 0), (-0.42, 0.55), (-0.3, 0.74)]
    dens = [catmull([(i, (x, y)) for i, (x, y) in enumerate(fr + fr[:1])], k * len(fr) / 60) for k in range(60)]
    v, f = loft([ring(G(x, y, 0), G(x, y, 0).normalized(), G(0, 0, 1), 0.035, 0.05, 8, 3) for x, y in dens], 8, closed=True)
    t.part("plate", (0, 0, 0), [([curve(p) for p in v], f, "paint_body"), bx("metal_frame", (0, 0, 0.0), (0.13, 0.4, 0.09), 0.5), bx("metal_frame", (0, 0, 0.0), (0.4, 0.1, 0.07), 0.5),
                                tb("rubber_hose", [(0.12, 0.14, -0.05), (0.13, 0, -0.13), (0.12, -0.14, -0.05)], [0.022] * 3, 8)])
    pv, pf = [G(0, 0, 0)], []
    for q in (0.5, 1.0):
        pv += [G(x * q, y * q, 0) for x, y in dens]
    for i in range(60):
        j = (i + 1) % 60
        pf += [(0, 1 + i, 1 + j), (1 + i, 61 + i, 61 + j, 1 + j)]
    t.part("pane", (0, 0, 0), [([curve(p) for p in pv], pf, "glass_pane")])
    t.part("ring", (0, 0, 0.05), [bx("glow_port", (0, 0, 0), (0.07, 0.3, 0.03), 0.5)])
    t.save(OUT, PREV, view=((0, 0, 0), 3.2, -30))
