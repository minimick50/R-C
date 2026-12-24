"""Builds Jax's gadgets (assets/models/gun_*.glb), sculpted chunky and worn like the ones on the character sheet.
Barrels point along +Z, up is +Y, the hand is at the origin; all coordinates here are Godot's. The muzzle points and the names
of the moving parts (Core, Blade) are used by scripts/player/gear.gd and player.gd.
Run: python guns.py <out_dir> [preview_dir] [name ...]      (needs bpy, numpy and scikit-image)"""
import math
import os
import sys

import bpy  # noqa: F401
import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from common import *  # noqa: E402,F403
from forge import X, Y, Z, groove, lathe, piece, ring_at, rows, spin, studs, sym  # noqa: E402
from sculpt import V, ball, blade, box, cap, chain, disc, ell, hoop, smax, smin, step  # noqa: E402

OUT, PREV, ONLY = sys.argv[1], (sys.argv[2] if len(sys.argv) > 2 else ""), sys.argv[3:]
reset()
paint(paint_orange=((0.92, 0.45, 0.13), 0.38, 0.15), paint_cream=((0.93, 0.9, 0.83), 0.35, 0.1), paint_pink=((0.88, 0.22, 0.42), 0.38, 0.15), paint_teal=((0.2, 0.48, 0.45), 0.4, 0.15), paint_blue=((0.28, 0.52, 0.85), 0.35, 0.15), paint_violet=((0.45, 0.36, 0.72), 0.38, 0.15),
      metal_gun=((0.42, 0.44, 0.48), 0.34, 0.85), steel_part=((0.66, 0.68, 0.72), 0.3, 0.9), dark_grip=((0.12, 0.12, 0.14), 0.65, 0.1), brass_part=((0.84, 0.62, 0.3), 0.28, 0.9), wood_stock=((0.46, 0.3, 0.17), 0.7, 0), leather_wrap=((0.38, 0.24, 0.15), 0.6, 0),
      glow_amber=((1.0, 0.6, 0.2), 0.2, 0, 3.0), glow_green=((0.5, 1.0, 0.4), 0.2, 0, 3.0), glow_cyan=((0.4, 0.8, 1.0), 0.2, 0, 3.2), glow_pink=((1.0, 0.35, 0.55), 0.2, 0, 3.0), glow_lilac=((0.75, 0.6, 1.0), 0.2, 0, 3.5), glow_teal=((0.3, 1.0, 0.8), 0.2, 0, 3.5), glow_ice=((0.55, 0.88, 1.0), 0.2, 0, 3.0),
      paint_krell=((0.95, 0.7, 0.13), 0.42, 0.2), paint_black=((0.09, 0.09, 0.11), 0.5, 0.3), glow_krell=((1.0, 0.36, 0.14), 0.2, 0, 3.2),
      glow_prism=((1.0, 0.78, 0.95), 0.2, 0, 3.0), glow_white=((1.0, 1.0, 1.0), 0.2, 0, 5.0), glow_grav=((0.72, 0.55, 1.0), 0.2, 0, 3.5), glow_disc=((0.55, 0.95, 0.85), 0.2, 0, 2.4), glow_gold=((1.0, 0.85, 0.3), 0.2, 0, 3.0), glow_pea=((0.55, 1.0, 0.45), 0.2, 0, 3.0))
def want(n):
    return not ONLY or n in ONLY


def grip(main="dark_grip"):
    a = math.radians(-15)
    up, back = V(0, math.cos(a), math.sin(a)), V(0, -math.sin(a), math.cos(a))

    def handle(Q):
        d = box(Q, (0, -0.085, -0.008), (0.032, 0.095, 0.046), 0.026, [X, up, back])
        t = (Q - V(0, -0.085, -0.008)) @ up
        front = step(0.0, 0.04, (Q - V(0, -0.085, -0.008)) @ back)
        return d + 0.0055 * np.cos(t * 150) * front

    def metal(Q):
        guard = chain(Q, [(0, -0.008, 0.052), (0, -0.078, 0.066), (0, -0.092, 0.105), (0, -0.060, 0.138), (0, 0.0, 0.142)], [0.0095] * 5, 0.012)
        trig = chain(Q, [(0, -0.008, 0.088), (0, -0.040, 0.092), (0, -0.060, 0.104)], [0.010, 0.0085, 0.007], 0.006)
        cap_ = box(Q, (0, -0.172, -0.034), (0.036, 0.015, 0.050), 0.010, [X, up, back])
        return np.minimum(np.minimum(guard, trig), np.minimum(cap_, studs([(0.031, -0.060, -0.002), (0.030, -0.125, -0.020)], 0.008)(Q)))
    return [piece(main, handle, 700), piece("metal_gun", metal, 900)]


def go(name, body, extra=(), view=((0, 0.03, 0.22), 1.5, -62), with_grip=True):
    t = Thing(name)
    t.part("body", (0, 0, 0), (grip() if with_grip else []) + body)
    for n, piv, ps in extra:
        t.part(n, piv, ps)
    t.save(OUT, PREV, samples=20, distance=0.08, view=view)


if want("blaster"):
    def shell(Q):
        d = smin(box(Q, (0, 0.058, 0.085), (0.066, 0.068, 0.165), 0.045), ell(Q, (0, 0.050, 0.20), (0.062, 0.062, 0.10)), 0.05)
        d = groove(groove(d, Q[:, 2] - 0.005), Q[:, 2] - 0.155)
        return smax(d, -disc(sym(Q), (0.070, 0.055, 0.080), X, 0.040, 0.014, 0.004), 0.006)

    def rail(Q):
        d = box(Q, (0, 0.128, 0.075), (0.026, 0.020, 0.150), 0.012)
        fin, _ = blade(Q, [(0, 0.120, -0.06), (0, 0.165, -0.085), (0, 0.190, -0.145)], [0.045, 0.036, 0.006], [0.013, 0.011, 0.005], (0, 0.4, 1))
        return smin(d, fin, 0.015)

    def barrel(Q):
        d = lathe([(0.20, 0.050), (0.235, 0.034), (0.425, 0.034), (0.455, 0.050), (0.50, 0.060), (0.532, 0.052)], 0.055)(Q)
        d = smax(d, -cap(Q, (0, 0.055, 0.49), (0, 0.055, 0.60), 0.032), 0.005)
        tank = groove(cap(Q, (0, -0.018, 0.17), (0, -0.018, 0.345), 0.030), Q[:, 2] - 0.26)
        clamp = np.minimum(hoop(Q, (0, -0.018, 0.20), Z, 0.031, 0.007, 0.012), hoop(Q, (0, -0.018, 0.33), Z, 0.031, 0.007, 0.012))
        rims = hoop(sym(Q), (0.066, 0.055, 0.080), X, 0.038, 0.009)
        return np.min(np.stack([d, tank, clamp, rims, studs([(0.052, 0.105, -0.03), (0.052, 0.105, 0.14), (0.055, 0.005, -0.02)])(Q)]), axis=0)

    def vents(Q):
        d = box(Q, (0, 0.050, -0.085), (0.050, 0.050, 0.022), 0.014)
        return np.minimum(d + 0.006 * np.sign(np.sin(Q[:, 1] * 230)) * step(-0.09, -0.10, Q[:, 2]), chain(Q, [(0.03, 0.0, -0.08), (0.058, -0.03, 0.02), (0.045, -0.035, 0.12), (0.02, -0.02, 0.18)], [0.0095] * 4, 0.01))
    go("gun_blaster", [piece("paint_orange", shell, 2200), piece("paint_cream", rail, 700), piece("metal_gun", barrel, 2600), piece("dark_grip", vents, 900),
                       piece("glow_amber", lambda Q: np.minimum(rows(ring_at(0.055, 0.041, 0.011, 0.013), (0.270, 0.325, 0.380))(Q), np.minimum(ell(sym(Q), (0.064, 0.055, 0.080), (0.012, 0.030, 0.030)), box(Q, (0, 0.146, 0.09), (0.009, 0.006, 0.06), 0.004))), 900)])
if want("crossbow"):
    def stock(Q):
        d = smin(box(Q, (0, 0.022, 0.16), (0.040, 0.046, 0.26), 0.030), ell(Q, (0, 0.000, -0.09), (0.036, 0.056, 0.075)), 0.05)
        return groove(d + 0.0025 * np.sin(Q[:, 0] * 160 + 3 * np.sin(Q[:, 2] * 22) + Q[:, 1] * 90), Q[:, 2] - 0.30)

    def limb(Q):
        m = sym(Q)
        d, _ = blade(m, [(0.02, 0.058, 0.425), (0.12, 0.066, 0.475), (0.235, 0.070, 0.455), (0.330, 0.066, 0.370), (0.385, 0.062, 0.270)], [0.034, 0.038, 0.030, 0.022, 0.010], [0.020, 0.019, 0.016, 0.013, 0.008], (0, 1, 0.15))
        block = box(Q, (0, 0.056, 0.405), (0.056, 0.050, 0.070), 0.018)
        return np.minimum(smin(d, block, 0.03), cap(Q, (0, 0.056, 0.46), (0, 0.056, 0.53), 0.030, 0.022))

    def brass(Q):
        m = sym(Q)
        rail = smax(box(Q, (0, 0.082, 0.19), (0.020, 0.014, 0.26), 0.007), -cap(Q, (0, 0.100, -0.1), (0, 0.100, 0.6), 0.013), 0.003)
        wheels = groove(disc(m, (0.378, 0.063, 0.292), Y, 0.034, 0.014, 0.006), np.hypot(m[:, 0] - 0.378, m[:, 2] - 0.292) - 0.022)
        crank = np.minimum(disc(Q, (0.052, 0.015, 0.060), X, 0.034, 0.014, 0.006), chain(Q, [(0.066, 0.015, 0.060), (0.074, 0.060, 0.072), (0.105, 0.064, 0.074)], [0.009, 0.008, 0.012], 0.004))
        return np.min(np.stack([rail, wheels, crank, hoop(Q, (0, 0.022, 0.245), Z, 0.052, 0.008, 0.014), studs([(0.056, 0.075, 0.375), (0.056, 0.036, 0.435)])(Q)]), axis=0)

    def string(Q):
        m = sym(Q)
        return np.minimum(cap(m, (0.376, 0.072, 0.268), (0.010, 0.094, 0.130), 0.0065), cap(m, (0.352, 0.056, 0.320), (0.045, 0.040, 0.36), 0.005))

    def bolt(Q):
        head = lathe([(0.545, 0.012), (0.565, 0.028), (0.600, 0.020), (0.668, 0.003)], 0.098)(Q)
        return np.minimum(head, cap(Q, (0, 0.098, 0.16), (0, 0.098, 0.56), 0.0095))
    go("gun_crossbow", [piece("wood_stock", stock, 1700), piece("metal_gun", limb, 2000), piece("brass_part", brass, 2400), piece("glow_green", lambda Q: np.minimum(string(Q), ell(sym(Q), (0.058, 0.056, 0.405), (0.008, 0.020, 0.026))), 900, 0.0036), piece("steel_part", bolt, 600, 0.0036),
                        piece("leather_wrap", lambda Q: smax(np.abs(box(Q, (0, 0.022, 0.16), (0.040, 0.046, 0.26), 0.030) - 0.003) - 0.006, np.abs(Q[:, 2] - 0.185) - 0.038, 0.004) + 0.002 * np.sin(Q[:, 2] * 420), 700)], view=((0, 0.03, 0.25), 1.75, -50))
if want("phaser"):
    def pod(Q):
        d = ell(Q, (0, 0.052, 0.095), (0.088, 0.086, 0.195))
        d = smin(d, box(Q, (0, 0.095, 0.03), (0.030, 0.050, 0.110), 0.026), 0.04)
        for z in (0.035, 0.115, 0.190):
            d = groove(d, Q[:, 2] - z, 0.0075, 0.012)
        return d

    def nozzle(Q):
        d = lathe([(0.235, 0.066), (0.275, 0.052), (0.34, 0.030), (0.45, 0.026), (0.485, 0.034), (0.505, 0.030)], 0.045)(Q)
        s = spin(Q, 0.045, 3, math.pi / 2)
        prong, _ = blade(s, [(0.030, 0, 0.34), (0.066, 0, 0.42), (0.070, 0, 0.50), (0.040, 0, 0.575)], [0.017, 0.018, 0.013, 0.004], [0.010, 0.010, 0.008, 0.004], (0, 1, 0))
        return np.minimum(d, prong)
    go("gun_phaser", [piece("paint_cream", pod, 2400), piece("paint_blue", lambda Q: np.minimum(smax(ell(Q, (0, 0.052, 0.095), (0.093, 0.091, 0.200)), np.maximum(Q[:, 1] - 0.028, -0.2 - Q[:, 2]), 0.008), smax(ell(Q, (0, 0.052, 0.095), (0.093, 0.091, 0.200)), Q[:, 2] + 0.045, 0.008)), 1100),
                      piece("metal_gun", nozzle, 2200), piece("steel_part", lambda Q: np.minimum(rows(ring_at(0.045, 0.034, 0.008, 0.010), (0.36, 0.40, 0.44))(Q), np.minimum(hoop(Q, (0, 0.049, 0.245), Z, 0.067, 0.010, 0.014), studs([(0.074, 0.078, 0.075), (0.074, 0.078, 0.150)])(Q))), 1000),
                      piece("glow_cyan", lambda Q: np.minimum(smax(np.abs(ell(Q, (0, 0.052, 0.095), (0.082, 0.080, 0.189))) - 0.004, np.min(np.abs(np.stack([Q[:, 2] - z for z in (0.035, 0.115, 0.190)])), axis=0) - 0.0075, 0.002), np.minimum(ball(Q, (0, 0.045, 0.545), 0.027), box(Q, (0, 0.146, 0.02), (0.009, 0.005, 0.06), 0.004))), 1200)])
if want("scattergun"):
    def body(Q):
        d = smin(box(Q, (0, 0.040, 0.10), (0.076, 0.080, 0.180), 0.040), box(Q, (0, 0.055, -0.075), (0.050, 0.055, 0.055), 0.035), 0.05)
        d = groove(groove(d, Q[:, 2] - 0.195), Q[:, 1] - 0.018 - 0.3 * np.maximum(Q[:, 2] - 0.1, 0))
        return smax(d, -box(sym(Q), (0.082, 0.060, 0.085), (0.014, 0.024, 0.060), 0.008), 0.006)

    def pipes(Q):
        m = sym(Q)
        b = cap(m, (0.042, 0.064, 0.22), (0.042, 0.064, 0.585), 0.042) + 0.004 * step(0.25, 0.27, m[:, 2]) * np.sign(np.sin(m[:, 2] * 115)) * step(0.50, 0.48, m[:, 2])
        lip = hoop(m, (0.042, 0.064, 0.590), Z, 0.042, 0.013, 0.018)
        b = smax(np.minimum(b, lip), -cap(m, (0.042, 0.064, 0.54), (0.042, 0.064, 0.70), 0.030), 0.004)
        yoke = np.minimum(box(Q, (0, 0.064, 0.30), (0.092, 0.052, 0.016), 0.010), box(Q, (0, 0.064, 0.52), (0.092, 0.052, 0.014), 0.010))
        return np.minimum(np.minimum(b, yoke), studs([(0.078, 0.095, 0.02), (0.078, 0.095, 0.155), (0.076, 0.010, 0.05)])(Q))

    def pump(Q):
        d = box(Q, (0, -0.032, 0.385), (0.062, 0.042, 0.100), 0.026)
        return np.minimum(d + 0.005 * np.sin(Q[:, 2] * 210), cap(Q, (0, -0.030, 0.20), (0, -0.030, 0.53), 0.018))
    go("gun_scattergun", [piece("paint_pink", body, 2400), piece("metal_gun", pipes, 3200), piece("dark_grip", pump, 1000), piece("paint_cream", lambda Q: np.minimum(box(Q, (0, 0.128, 0.09), (0.034, 0.018, 0.130), 0.012), box(Q, (0, 0.045, -0.135), (0.044, 0.060, 0.012), 0.010)), 500),
                          piece("glow_pink", lambda Q: np.min(np.stack([box(sym(Q), (0.070, 0.060, 0.047 + 0.038 * k), (0.008, 0.017, 0.013), 0.006) for k in range(3)] + [disc(sym(Q), (0.042, 0.064, 0.548), Z, 0.029, 0.005, 0.002), box(Q, (0, 0.147, 0.09), (0.010, 0.005, 0.07), 0.004)]), axis=0), 900)])
if want("arc"):
    def body(Q):
        d = smin(ell(Q, (0, 0.045, 0.065), (0.070, 0.082, 0.150)), box(Q, (0, 0.040, 0.13), (0.046, 0.054, 0.090), 0.028), 0.04)
        return groove(groove(d, Q[:, 2] - 0.115), Q[:, 2] + 0.02)

    def coil(Q):
        d = np.full(len(Q), 1e9)
        for k in range(6):
            d = np.minimum(d, hoop(Q, (0, 0.05, 0.235 + 0.040 * k), Z, 0.058 - 0.0035 * k, 0.0135))
        drum = disc(Q, (0, 0.062, 0.01), X, 0.048, 0.088, 0.010)
        return np.min(np.stack([d, groove(drum, np.abs(Q[:, 0]) - 0.074), studs([(0.060, 0.090, 0.075), (0.060, 0.010, 0.10)])(Q)]), axis=0)

    def claw(Q):
        s = spin(Q, 0.05, 3, math.pi / 2)
        c, _ = blade(s, [(0.030, 0, 0.44), (0.088, 0, 0.485), (0.108, 0, 0.545), (0.078, 0, 0.605), (0.040, 0, 0.622)], [0.018, 0.021, 0.017, 0.010, 0.004], [0.012, 0.012, 0.010, 0.008, 0.004], (0, 1, 0))
        return np.minimum(c, lathe([(0.17, 0.030), (0.46, 0.028), (0.485, 0.044), (0.505, 0.036)])(Q))
    go("gun_arc", [piece("paint_cream", body, 1700), piece("paint_violet", lambda Q: np.minimum(smax(ell(Q, (0, 0.045, 0.065), (0.076, 0.088, 0.156)), 0.075 - Q[:, 1], 0.008), box(Q, (0, 0.128, 0.05), (0.018, 0.026, 0.085), 0.014)), 1000), piece("brass_part", coil, 3000), piece("steel_part", claw, 1900),
                   piece("glow_lilac", lambda Q: np.min(np.stack([ball(Q, (0, 0.05, 0.560), 0.030), disc(Q, (0, 0.062, 0.01), X, 0.026, 0.092, 0.005), cap(Q, (0, 0.05, 0.22), (0, 0.05, 0.45), 0.036)]), axis=0), 1000)])
if want("seeker"):
    def pod(Q):
        d = box(Q, (0, 0.115, 0.265), (0.132, 0.122, 0.205), 0.044)
        d = groove(groove(d, Q[:, 2] - 0.170), Q[:, 2] - 0.355)
        for ix in (-1, 1):
            for iy in (-1, 1):
                d = smax(d, -cap(Q, (0.060 * ix, 0.115 + 0.056 * iy, 0.42), (0.060 * ix, 0.115 + 0.056 * iy, 0.60), 0.043), 0.006)
        return d

    def rims(Q):
        d = np.full(len(Q), 1e9)
        for ix in (-1, 1):
            for iy in (-1, 1):
                d = np.minimum(d, hoop(Q, (0.060 * ix, 0.115 + 0.056 * iy, 0.468), Z, 0.044, 0.009, 0.012))
        fin = np.minimum(box(sym(Q), (0.140, 0.115, 0.18), (0.014, 0.060, 0.095), 0.010), box(Q, (0, 0.248, 0.24), (0.040, 0.014, 0.120), 0.010))
        return np.min(np.stack([d, fin, studs([(0.112, 0.216, 0.12), (0.112, 0.216, 0.40), (0.112, 0.014, 0.12), (0.112, 0.014, 0.40)], 0.010)(Q)]), axis=0)

    def missiles(Q):
        d = np.full(len(Q), 1e9)
        for ix in (-1, 1):
            for iy in (-1, 1):
                c = Q - V(0.060 * ix, 0.115 + 0.056 * iy - 0.05, 0)
                d = np.minimum(d, lathe([(0.42, 0.030), (0.470, 0.030), (0.500, 0.022), (0.535, 0.003)])(c))
        return d
    go("gun_seeker", [piece("dark_grip", lambda Q: np.minimum(box(Q, (0, 0.000, 0.065), (0.056, 0.056, 0.125), 0.022), box(Q, (0, 0.115, 0.050), (0.090, 0.085, 0.022), 0.016) + 0.005 * np.sin(Q[:, 0] * 190)), 1000), piece("paint_teal", pod, 2600, 0.005), piece("metal_gun", rims, 2600),
                      piece("paint_cream", lambda Q: smax(np.abs(box(Q, (0, 0.115, 0.265), (0.132, 0.122, 0.205), 0.044) - 0.003) - 0.006, np.abs(Q[:, 2] - 0.262) - 0.026, 0.004), 900), piece("glow_teal", lambda Q: np.minimum(missiles(Q), box(sym(Q), (0.154, 0.115, 0.18), (0.004, 0.034, 0.012), 0.003)), 1300)], view=((0, 0.06, 0.24), 1.6, -58))
if want("frost"):
    def shell(Q):
        d = lathe([(0.10, 0.050), (0.145, 0.082), (0.40, 0.074), (0.455, 0.050)], 0.062)(Q)
        for z in (0.205, 0.285, 0.365):
            d = groove(d, Q[:, 2] - z, 0.008, 0.013)
        return smin(d, box(Q, (0, 0.024, 0.075), (0.044, 0.056, 0.115), 0.028), 0.03)

    def flask(Q):
        t = cap(Q, (-0.085, 0.142, 0.055), (0.085, 0.142, 0.055), 0.058)
        return groove(groove(t, np.abs(Q[:, 0]) - 0.052), Q[:, 0], 0.003, 0.003)

    def fit(Q):
        d = np.minimum(hoop(sym(Q), (0.064, 0.142, 0.055), X, 0.059, 0.009, 0.014), chain(Q, [(0.10, 0.12, 0.09), (0.118, 0.07, 0.15), (0.088, 0.05, 0.20)], [0.012] * 3, 0.01))
        nose = lathe([(0.440, 0.054), (0.462, 0.058), (0.490, 0.044)], 0.062)(Q)
        return np.min(np.stack([d, nose, disc(Q, (0, 0.205, 0.055), Y, 0.024, 0.014, 0.005), studs([(0.050, 0.055, 0.0), (0.050, 0.0, 0.12)])(Q)]), axis=0)

    def ice(Q):
        core = lathe([(0.45, 0.038), (0.52, 0.030), (0.625, 0.002)], 0.062, 1.3)(Q)
        s = spin(Q, 0.062, 5, 0.3)
        sh = cap(s, (0.040, 0, 0.455), (0.082, 0, 0.555), 0.017, 0.002)
        s2 = spin(Q, 0.062, 5, 0.93)
        return np.minimum(np.minimum(core, sh), cap(s2, (0.045, 0, 0.45), (0.095, 0, 0.505), 0.014, 0.002))
    go("gun_frost", [piece("paint_cream", shell, 2400), piece("paint_blue", flask, 1300), piece("metal_gun", fit, 1900), piece("glow_ice", lambda Q: np.minimum(ice(Q), smax(np.abs(np.hypot(Q[:, 0], Q[:, 1] - 0.062) - 0.068) - 0.005, np.min(np.abs(np.stack([Q[:, 2] - z for z in (0.205, 0.285, 0.365)])), axis=0) - 0.007, 0.002)), 2200, 0.0038)])
if want("prism"):
    def body(Q):
        d = smin(box(Q, (0, 0.085, 0.175), (0.094, 0.090, 0.165), 0.042), box(Q, (0, 0.030, 0.06), (0.050, 0.065, 0.140), 0.030), 0.04)
        d = groove(groove(d, Q[:, 2] - 0.105), Q[:, 0], 0.003)
        return smax(d, -disc(sym(Q), (0.098, 0.090, 0.200), X, 0.050, 0.014, 0.004), 0.006)

    def brass(Q):
        s = spin(Q, 0.08, 4, math.pi / 4)
        arm, _ = blade(s, [(0.075, 0, 0.30), (0.118, 0, 0.39), (0.122, 0, 0.50), (0.090, 0, 0.60), (0.060, 0, 0.645)], [0.026, 0.028, 0.022, 0.013, 0.005], [0.014, 0.014, 0.012, 0.010, 0.005], (0, 1, 0))
        col = np.minimum(hoop(Q, (0, 0.080, 0.345), Z, 0.082, 0.017, 0.018), hoop(sym(Q), (0.094, 0.090, 0.200), X, 0.048, 0.010))
        return np.min(np.stack([arm, col, hoop(Q, (0, 0.080, 0.52), Z, 0.112, 0.008, 0.012), studs([(0.082, 0.155, 0.06), (0.082, 0.155, 0.29), (0.082, 0.020, 0.29)], 0.010)(Q)]), axis=0)
    go("gun_prism", [piece("paint_cream", body, 2300, 0.005), piece("brass_part", brass, 3000), piece("dark_grip", lambda Q: np.minimum(box(Q, (0, 0.070, 0.005), (0.080, 0.070, 0.024), 0.016) + 0.005 * np.sin(Q[:, 1] * 200), lathe([(0.30, 0.066), (0.365, 0.070)], 0.08)(Q)), 900),
                     piece("glow_prism", lambda Q: np.minimum(lathe([(0.362, 0.052), (0.41, 0.076), (0.55, 0.070), (0.605, 0.018)], 0.08, 1.35)(Q), ell(sym(Q), (0.090, 0.090, 0.200), (0.014, 0.038, 0.038))), 900)], [("Core", (0, 0.08, 0.5), [el("glow_white", (0, 0, 0), (0.05, 0.05, 0.05), 16, 10)])])
if want("grav"):
    def body(Q):
        d = lathe([(0.055, 0.062), (0.105, 0.094), (0.33, 0.086), (0.405, 0.058)], 0.08)(Q)
        d = smin(d, box(Q, (0, 0.022, 0.055), (0.046, 0.058, 0.110), 0.028), 0.04)
        s = spin(Q, 0.08, 6)
        return smax(d, -box(s, (0.094, 0, 0.215), (0.012, 0.020, 0.055), 0.010), 0.006)

    def brass(Q):
        s = spin(Q, 0.08, 4, math.pi / 4)
        claw = chain(s, [(0.070, 0, 0.385), (0.135, 0, 0.430), (0.158, 0, 0.510), (0.132, 0, 0.590), (0.088, 0, 0.640)], [0.026, 0.023, 0.020, 0.015, 0.006], 0.02)
        kn = ball(s, (0.135, 0, 0.430), 0.029)
        bands = np.minimum(hoop(Q, (0, 0.08, 0.130), Z, 0.094, 0.015, 0.019), hoop(Q, (0, 0.08, 0.300), Z, 0.089, 0.015, 0.019))
        return np.min(np.stack([smin(claw, kn, 0.01), bands, hoop(Q, (0, 0.08, 0.400), Z, 0.060, 0.014, 0.018)]), axis=0)
    go("gun_grav", [piece("paint_violet", body, 2300), piece("brass_part", brass, 3200), piece("dark_grip", lambda Q: np.minimum(lathe([(0.02, 0.040), (0.06, 0.068)], 0.08)(Q), chain(Q, [(0.06, 0.02, 0.0), (0.105, 0.03, 0.10), (0.108, 0.055, 0.22), (0.07, 0.07, 0.36)], [0.013] * 4, 0.01)), 700),
                    piece("glow_grav", lambda Q: smax(np.abs(np.hypot(Q[:, 0], Q[:, 1] - 0.08) - 0.080) - 0.005, np.abs(Q[:, 2] - 0.215) - 0.050, 0.004), 900)], [("Core", (0, 0.08, 0.56), [el("glow_grav", (0, 0, 0), (0.062, 0.062, 0.062), 18, 12)])])
if want("disc"):
    def cuff(Q):
        d = lathe([(-0.05, 0.066), (0.02, 0.070), (0.19, 0.060)], 0.0, 2.6)(Q)
        return groove(groove(d, Q[:, 2] - 0.045), Q[:, 2] - 0.115) + 0.002 * np.sin(Q[:, 2] * 300)

    def arm(Q):
        d = np.minimum(hoop(Q, (0, 0.0, -0.035), Z, 0.066, 0.012, 0.018), hoop(Q, (0, 0.0, 0.180), Z, 0.060, 0.012, 0.018))
        fork = chain(sym(Q), [(0.028, 0.050, 0.120), (0.034, 0.110, 0.180), (0.032, 0.155, 0.260), (0.028, 0.160, 0.340)], [0.022, 0.020, 0.018, 0.022], 0.02)
        hub = disc(sym(Q), (0.030, 0.160, 0.340), X, 0.034, 0.014, 0.006)
        gear = disc(Q, (0, 0.085, 0.120), X, 0.036, 0.022, 0.005) + 0.005 * np.sign(np.sin(np.arctan2(Q[:, 1] - 0.085, Q[:, 2] - 0.120) * 10))
        return np.min(np.stack([d, fork, hub, gear]), axis=0)

    def saw(Q):
        a, r = np.arctan2(Q[:, 1] - 0, Q[:, 2]), np.hypot(Q[:, 1], Q[:, 2])
        k = (a / (2 * math.pi / 11)) % 1.0
        edge = 0.158 + 0.045 * (1 - k)
        d = smax((r - edge) * 0.75, np.abs(Q[:, 0]) - 0.011 * step(0.215, 0.12, r) - 0.003, 0.004)
        return smax(d, -(np.abs(r - 0.105) - 0.026), 0.004)
    go("gun_disc", [piece("leather_wrap", cuff, 1300), piece("brass_part", arm, 2600), piece("steel_part", studs([(0.064, 0.0, 0.02), (0.060, 0.030, 0.145)], 0.010), 160)],
       [("Blade", (0, 0.16, 0.34), [piece("steel_part", saw, 2200, 0.004), piece("glow_disc", lambda Q: np.minimum(hoop(Q, (0, 0, 0), X, 0.106, 0.025, 0.007), disc(Q, (0, 0, 0), X, 0.030, 0.016, 0.005)), 900), piece("brass_part", lambda Q: hoop(Q, (0, 0, 0), X, 0.150, 0.010, 0.013), 700)])])
# Jax's stamp hammer: a sorting office's date stamp, the size of a bucket, on the end of a stick
if want("hammer"):
    t = Thing("gun_hammer")
    C = (0, 0.70, 0)

    def grip(Q):
        d = chain(Q, [(0, -0.14, 0), (0, 0.02, 0), (0, 0.16, 0)], [0.037, 0.032, 0.036], 0.03)
        return d + 0.004 * np.sin(Q[:, 1] * 95 + np.arctan2(Q[:, 2], Q[:, 0]))

    def haft(Q):
        d = chain(Q, [(0, 0.15, 0), (0, 0.36, 0), (0, 0.56, 0)], [0.030, 0.027, 0.040], 0.03)
        yoke = smax(box(Q, (0, 0.575, 0), (0.062, 0.040, 0.058), 0.018), -box(sym(Q), (0.066, 0.575, 0), (0.014, 0.020, 0.030), 0.005), 0.004)
        return np.minimum(d, yoke)

    def barrel(Q):
        d = disc(Q, C, X, 0.128, 0.108, 0.030)
        d = smin(d, box(Q, (0, 0.835, 0), (0.060, 0.022, 0.046), 0.014), 0.02)
        for x in (-0.052, 0.052):
            d = groove(d, Q[:, 0] - x)
        return smax(d, -box(np.stack([Q[:, 0], Q[:, 1], np.abs(Q[:, 2])], axis=1), (0, 0.70, 0.128), (0.036, 0.036, 0.022), 0.008), 0.005)

    def steel(Q):
        m = sym(Q)
        neck = lathe_x(m, [(0.095, 0.104), (0.125, 0.092), (0.150, 0.100), (0.168, 0.140), (0.186, 0.144)])
        bolts = 1e9
        for k in range(6):
            a = k * math.tau / 6
            bolts = np.minimum(bolts, cap(m, (0.10, 0.70 + math.cos(a) * 0.104, math.sin(a) * 0.104), (0.166, 0.70 + math.cos(a) * 0.118, math.sin(a) * 0.118), 0.011))
        return np.minimum(neck, bolts)

    def rubber(Q):
        m = sym(Q)
        r = np.hypot(m[:, 1] - 0.70, m[:, 2])
        d = disc(m, (0.200, 0.70, 0), X, 0.150, 0.020, 0.008)
        # The die: two rings, and an envelope in the middle
        ring = np.minimum(np.abs(r - 0.128), np.abs(r - 0.098)) - 0.007
        y, z = m[:, 1] - 0.70, np.abs(m[:, 2])
        env = np.minimum(np.maximum(np.maximum(np.abs(y) - 0.042, z - 0.062), -np.maximum(np.abs(y) - 0.032, z - 0.052)), np.abs(y - 0.038 + z * 0.78) * 0.8 - 0.005 + 10 * (z > 0.058))
        die = np.maximum(np.minimum(ring, env), np.abs(m[:, 0] - 0.222) - 0.009)
        return np.minimum(d, die)

    def brass(Q):
        m = sym(Q)
        return np.min(np.stack([hoop(m, (0.112, 0.70, 0), X, 0.122, 0.014, 0.018), hoop(Q, (0, 0.165, 0), Y, 0.037, 0.011, 0.016), hoop(Q, (0, -0.150, 0), Y, 0.032, 0.014, 0.018),
                                hoop(Q, (0, 0.525, 0), Y, 0.043, 0.012, 0.018), cap(Q, (0, 0.85, -0.030), (0, 0.85, 0.030), 0.013)]), axis=0)

    def lathe_x(Q, rows):
        """A round thing along X, given as (x, radius) pairs."""
        r = np.hypot(Q[:, 1] - 0.70, Q[:, 2])
        xs, rs = zip(*rows)
        want_ = np.interp(Q[:, 0], xs, rs)
        return np.maximum((r - want_) * 0.8, np.maximum(xs[0] - Q[:, 0], Q[:, 0] - xs[-1]))
    t.part("body", (0, 0, 0), [piece("leather_wrap", grip, 900), piece("metal_gun", haft, 900), piece("paint_orange", barrel, 1500), piece("steel_part", steel, 2200), piece("dark_grip", rubber, 2600, 0.004), piece("brass_part", brass, 1300),
                               piece("glow_cyan", lambda Q: np.minimum(box(np.stack([Q[:, 0], Q[:, 1], np.abs(Q[:, 2])], axis=1), (0, 0.70, 0.116), (0.030, 0.030, 0.012), 0.005), box(sym(Q), (0.056, 0.575, 0), (0.006, 0.014, 0.024), 0.004)), 500)])
    t.save(OUT, PREV, samples=20, distance=0.08, view=((0, 0.45, 0), 2.4, -20))
# The Krell's own: square, heavy and stamped out by the thousand
if want("krell"):
    def frame(Q):
        d = box(Q, (0, 0.050, 0.10), (0.050, 0.058, 0.200), 0.012)
        d = smax(d, (Q[:, 1] - 0.108) + 0.55 * np.maximum(Q[:, 2] - 0.19, 0), 0.006)
        d = np.minimum(d, box(Q, (0, 0.040, -0.165), (0.030, 0.050, 0.075), 0.012))
        for z in (-0.03, 0.10, 0.23):
            d = groove(d, Q[:, 2] - z)
        return smax(d, -box(sym(Q), (0.056, 0.055, 0.165), (0.014, 0.026, 0.045), 0.006), 0.004)

    def dark(Q):
        d = lathe([(0.26, 0.042), (0.30, 0.030), (0.52, 0.030), (0.545, 0.044), (0.64, 0.044), (0.655, 0.036)], 0.052)(Q)
        d = smax(d, -cap(Q, (0, 0.052, 0.60), (0, 0.052, 0.75), 0.024), 0.004)
        d = smax(d, -box(sym(Q), (0.045, 0.052, 0.592), (0.022, 0.012, 0.030), 0.005), 0.004)
        shroud = smax(box(Q, (0, 0.052, 0.38), (0.040, 0.044, 0.085), 0.010), -np.minimum(np.abs((Q[:, 2] - 0.30) % 0.042 - 0.021) - 0.010, 1), 0.004)
        mag = box(Q, (0, -0.075, 0.185), (0.026, 0.080, 0.046), 0.010, [X, V(0, math.cos(0.2), -math.sin(0.2)), V(0, math.sin(0.2), math.cos(0.2))])
        mag = mag + 0.003 * np.sign(np.sin(Q[:, 1] * 200))
        butt = box(Q, (0, 0.030, -0.250), (0.034, 0.072, 0.016), 0.012)
        return np.min(np.stack([d, shroud, mag, butt, studs([(0.050, 0.092, -0.06), (0.050, 0.092, 0.06), (0.050, 0.010, 0.02)], 0.009)(Q)]), axis=0)

    def black(Q):
        bands = smax(box(Q, (0, 0.050, 0.10), (0.053, 0.061, 0.195), 0.012), np.abs((Q[:, 2] + Q[:, 1] * 1.0 + 0.02) % 0.07 - 0.035) - 0.014, 0.002)
        bands = smax(bands, np.abs(Q[:, 2] - 0.035) - 0.052, 0.002)
        sight = np.minimum(box(Q, (0, 0.128, 0.06), (0.016, 0.014, 0.090), 0.006), box(Q, (0, 0.150, 0.10), (0.024, 0.024, 0.044), 0.010))
        return np.minimum(bands, sight)
    go("gun_krell", [piece("paint_krell", frame, 1700), piece("metal_gun", dark, 2600), piece("paint_black", black, 1300),
                     piece("glow_krell", lambda Q: np.min(np.stack([box(sym(Q), (0.043, 0.055, 0.165), (0.006, 0.020, 0.038), 0.004), disc(Q, (0, 0.150, 0.142), Z, 0.015, 0.006, 0.003), disc(Q, (0, 0.052, 0.612), Z, 0.022, 0.006, 0.003), box(Q, (0, 0.142, 0.012), (0.006, 0.005, 0.03), 0.003)]), axis=0), 700)])
if want("commander"):
    def frame(Q):
        d = box(Q, (0, 0.060, 0.14), (0.066, 0.076, 0.250), 0.014)
        d = smax(d, (Q[:, 1] - 0.136) + 0.6 * np.maximum(Q[:, 2] - 0.26, 0), 0.006)
        d = np.minimum(d, box(Q, (0, 0.050, -0.185), (0.036, 0.060, 0.085), 0.014))
        fin, _ = blade(sym(Q), [(0.060, 0.09, 0.02), (0.105, 0.12, -0.05), (0.120, 0.15, -0.15)], [0.040, 0.030, 0.006], [0.012, 0.010, 0.005], (0, 0.6, 1))
        d = smin(d, fin, 0.012)
        for z in (-0.02, 0.13, 0.27):
            d = groove(d, Q[:, 2] - z)
        return smax(d, -box(sym(Q), (0.072, 0.062, 0.200), (0.016, 0.034, 0.055), 0.006), 0.004)

    def dark(Q):
        m = sym(Q)
        twin = cap(m, (0.026, 0.078, 0.32), (0.026, 0.078, 0.80), 0.026) + 0.003 * np.sign(np.sin(Q[:, 2] * 120)) * step(0.72, 0.70, Q[:, 2])
        brake = smax(box(Q, (0, 0.078, 0.815), (0.064, 0.042, 0.040), 0.012), -np.minimum(cap(m, (0.026, 0.078, 0.78), (0.026, 0.078, 0.95), 0.018), np.abs((Q[:, 2] - 0.775) % 0.03 - 0.015) - 0.004 + 10 * (np.abs(Q[:, 0]) < 0.050)), 0.003)
        yoke = np.minimum(box(Q, (0, 0.070, 0.46), (0.062, 0.050, 0.018), 0.010), box(Q, (0, 0.070, 0.64), (0.062, 0.046, 0.014), 0.010))
        tube = smax(cap(Q, (0, -0.005, 0.30), (0, -0.005, 0.60), 0.040), -cap(Q, (0, -0.005, 0.54), (0, -0.005, 0.75), 0.030), 0.004)
        drum = groove(disc(Q, (0, -0.070, 0.215), Z, 0.075, 0.050, 0.012), Q[:, 2] - 0.215)
        butt = box(Q, (0, 0.040, -0.285), (0.040, 0.086, 0.018), 0.014)
        return np.min(np.stack([twin, brake, yoke, tube, drum, butt, studs([(0.066, 0.118, -0.04), (0.066, 0.118, 0.08), (0.066, 0.004, 0.04)], 0.010)(Q)]), axis=0)

    def black(Q):
        bands = smax(box(Q, (0, 0.060, 0.14), (0.069, 0.079, 0.245), 0.014), np.abs((Q[:, 2] + Q[:, 1]) % 0.08 - 0.04) - 0.016, 0.002)
        bands = smax(bands, np.abs(Q[:, 2] - 0.055) - 0.062, 0.002)
        rail = np.minimum(box(Q, (0, 0.152, 0.08), (0.020, 0.014, 0.140), 0.006), chain(Q, [(0, 0.150, -0.03), (0, 0.205, 0.0), (0, 0.205, 0.14), (0, 0.150, 0.18)], [0.013] * 4, 0.012))
        return np.minimum(bands, rail)
    go("gun_commander", [piece("paint_krell", frame, 2000), piece("metal_gun", dark, 3400), piece("paint_black", black, 1500),
                         piece("glow_krell", lambda Q: np.min(np.stack([box(sym(Q), (0.056, 0.062, 0.200), (0.007, 0.027, 0.047), 0.005), disc(sym(Q), (0.026, 0.078, 0.835), Z, 0.017, 0.006, 0.003), disc(Q, (0, -0.005, 0.575), Z, 0.028, 0.006, 0.003)] + [disc(Q, (0.052 * math.cos(k * 1.257), -0.070 + 0.052 * math.sin(k * 1.257), 0.268), Z, 0.011, 0.006, 0.003) for k in range(5)]), axis=0), 900)], view=((0, 0.03, 0.3), 2.0, -62))

# Pip's own: a toy of a thing with a glass bubble full of peas. The drum and the crown are only worn once he has earned them.
if want("pip"):
    def little_grip(Q):
        a = math.radians(-16)
        ax = [X, V(0, math.cos(a), math.sin(a)), V(0, -math.sin(a), math.cos(a))]
        d = box(Q, (0, -0.045, -0.004), (0.015, 0.048, 0.021), 0.013, ax)
        guard = chain(Q, [(0, -0.004, 0.022), (0, -0.040, 0.030), (0, -0.046, 0.050), (0, -0.030, 0.066), (0, 0.004, 0.068)], [0.0055] * 5, 0.008)
        return np.minimum(d + 0.0022 * np.cos(Q[:, 1] * 300) * step(0.0, 0.015, Q[:, 2] + 0.004), guard)

    def pod(Q):
        d = smin(ell(Q, (0, 0.034, 0.040), (0.040, 0.040, 0.074)), box(Q, (0, 0.022, 0.010), (0.026, 0.026, 0.046), 0.018), 0.03)
        fin, _ = blade(Q, [(0, 0.040, -0.026), (0, 0.062, -0.052), (0, 0.076, -0.090)], [0.024, 0.018, 0.004], [0.0075, 0.006, 0.003], (0, 0.5, 1))
        side, _ = blade(sym(Q), [(0.028, 0.030, -0.014), (0.050, 0.030, -0.046), (0.060, 0.026, -0.080)], [0.017, 0.013, 0.003], [0.006, 0.005, 0.003], (0, 0.2, 1))
        return groove(np.minimum(smin(d, fin, 0.012), smin(d, side, 0.010)), Q[:, 2] - 0.060, 0.0025, 0.003)

    def snout(Q):
        d = lathe([(0.085, 0.030), (0.110, 0.022), (0.150, 0.022), (0.168, 0.030), (0.196, 0.038), (0.212, 0.034)], 0.034)(Q)
        d = smax(d, -cap(Q, (0, 0.034, 0.186), (0, 0.034, 0.26), 0.022), 0.004)
        seat = hoop(Q, (0, 0.074, 0.030), Y, 0.024, 0.006, 0.008)
        return np.min(np.stack([d, seat, hoop(Q, (0, 0.034, 0.090), Z, 0.032, 0.006, 0.009), studs([(0.034, 0.048, 0.004), (0.034, 0.020, 0.004)], 0.005)(Q)]), axis=0)

    def bubble(Q):
        peas = np.minimum(ell(Q, (0, 0.092, 0.030), (0.027, 0.026, 0.027)), hoop(Q, (0, 0.034, 0.198), Z, 0.024, 0.004, 0.005))
        return np.minimum(peas, rows(ring_at(0.034, 0.024, 0.0045, 0.006), (0.122, 0.138))(Q))

    def drum(Q):
        d = groove(groove(disc(Q, (0, -0.004, 0.092), X, 0.040, 0.021, 0.007), Q[:, 0] - 0.012, 0.002, 0.003), Q[:, 0] + 0.012, 0.002, 0.003)
        return np.minimum(d, disc(Q, (0, -0.004, 0.092), X, 0.013, 0.028, 0.004))

    def drum_glow(Q):
        a = np.arctan2(Q[:, 1] + 0.004, Q[:, 2] - 0.092)
        k = np.round(a / (math.pi / 3)) * math.pi / 3
        P = sym(Q)
        return np.linalg.norm(P - np.stack([np.full(len(P), 0.020), -0.004 + 0.026 * np.sin(k), 0.092 + 0.026 * np.cos(k)], axis=1), axis=1) - 0.0062

    def crown(Q):
        d = lathe([(0.176, 0.036), (0.200, 0.042), (0.226, 0.054), (0.246, 0.072), (0.254, 0.074)], 0.034)(Q)
        d = smax(d, -lathe([(0.190, 0.024), (0.215, 0.032), (0.240, 0.052), (0.262, 0.070), (0.300, 0.080)], 0.034)(Q), 0.004)
        P = spin(Q, 0.034, 5, math.pi / 2)
        return np.minimum(d, ell(P, (0.074, 0.0, 0.252), (0.008, 0.008, 0.010)))

    def crown_glow(Q):
        return np.minimum(hoop(Q, (0, 0.034, 0.222), Z, 0.056, 0.005, 0.006), hoop(Q, (0, 0.034, 0.170), Z, 0.035, 0.005, 0.006))

    go("gun_pip", [piece("dark_grip", little_grip, 420, 0.0032, 0.01), piece("paint_orange", pod, 1100, 0.0032, 0.012), piece("brass_part", snout, 1200, 0.0032, 0.012),
                   piece("glow_pea", bubble, 520, 0.0032, 0.01)],
       [("Drum", (0, 0, 0), [piece("paint_cream", drum, 620, 0.0032, 0.01), piece("glow_pea", drum_glow, 260, 0.0028, 0.008)]),
        ("Crown", (0, 0, 0), [piece("brass_part", crown, 1100, 0.0032, 0.012), piece("glow_gold", crown_glow, 420, 0.003, 0.01)])], ((0, 0.03, 0.09), 0.62, -62), False)

# What the shops sell for him, made to hang on his hips: a first aid pouch and three poppers
if want("pipkit"):
    def pouch(Q):
        d = box(Q, (0, 0, 0), (0.024, 0.044, 0.052), 0.014)
        return groove(d, Q[:, 1] - 0.012 - 0.35 * np.abs(Q[:, 2]) * 0.4, 0.0025, 0.004)

    def cross(Q):
        return np.minimum(box(Q, (0.025, -0.012, 0), (0.005, 0.020, 0.0065), 0.002), box(Q, (0.025, -0.012, 0), (0.005, 0.0065, 0.020), 0.002))

    def buckle(Q):
        return np.minimum(box(Q, (0.025, 0.022, 0), (0.005, 0.008, 0.010), 0.002), hoop(Q, (0, 0.050, 0), X, 0.012, 0.004, 0.005))

    def balls(Q):
        return np.min(np.stack([ball(Q, (0, 0, z), 0.0215) for z in (-0.050, 0.0, 0.050)]), axis=0)

    def bands(Q):
        return np.min(np.stack([np.minimum(hoop(Q, (0, 0, z), Y, 0.0215, 0.0035, 0.005), cap(Q, (0, 0.020, z), (0, 0.034, z), 0.006, 0.0045)) for z in (-0.050, 0.0, 0.050)]
                               + [box(Q, (-0.012, 0.034, 0), (0.005, 0.007, 0.076), 0.004)]), axis=0)

    def sparks(Q):
        return np.min(np.stack([ball(Q, (0, 0.040, z), 0.0068) for z in (-0.050, 0.0, 0.050)]), axis=0)
    go("pip_pouch", [piece("paint_cream", pouch, 420, 0.003, 0.01), piece("paint_pink", cross, 160, 0.0026, 0.006), piece("brass_part", buckle, 260, 0.0026, 0.006)],
       (), ((0, 0, 0), 0.4, -62), False)
    go("pip_poppers", [piece("paint_teal", balls, 520, 0.003, 0.01), piece("brass_part", bands, 520, 0.0026, 0.006), piece("glow_pea", sparks, 160, 0.0024, 0.005)],
       (), ((0, 0, 0), 0.4, -62), False)
