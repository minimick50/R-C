"""Sculpted parts for town buildings (assets/models/town/*.glb): doors, windows, domes, roof gear and a guard hut. Each stands
with its back on a wall at z = 0 and its foot at y = 0 (Godot axes), so level code can hang it on any building.

Run:  python town.py <out_dir> [preview_dir] [name ...]      (needs bpy, numpy and scikit-image)
"""
import math
import os
import sys

import bpy  # noqa: F401
import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from common import *  # noqa: E402,F403
from forge import X, Y, Z, groove, lathe, piece, span, studs, sym  # noqa: E402
from sculpt import V, ball, blade, box, cap, chain, disc, ell, hoop, noise, smax, smin  # noqa: E402

OUT, PREV, ONLY = sys.argv[1], (sys.argv[2] if len(sys.argv) > 2 else ""), sys.argv[3:]
reset()
paint(plaster_clay=((0.78, 0.55, 0.36), 0.9, 0), planks_wood=((0.33, 0.18, 0.09), 0.8, 0), brass_gold=((0.8, 0.55, 0.22), 0.3, 0.9), paint_accent=((0.2, 0.45, 0.7), 0.5, 0.1), glow_warm=((1.0, 0.78, 0.46), 0.3, 0, 1.4),
      metal_iron=((0.33, 0.34, 0.37), 0.45, 0.8), plates_steel=((0.42, 0.41, 0.42), 0.5, 0.5), rubber_dark=((0.07, 0.07, 0.08), 0.7, 0), glow_cool=((0.5, 0.95, 1.0), 0.3, 0, 1.5), rust_pipe=((0.42, 0.24, 0.15), 0.8, 0.2), paint_krell=((0.95, 0.71, 0.15), 0.42, 0.2), glow_red=((1.0, 0.3, 0.2), 0.3, 0, 3.0))


def want(n):
    return not ONLY or n in ONLY


def go(name, parts, view, distance=0.35):
    t = Thing(name)
    t.part("body", (0, 0, 0), parts)
    t.save(OUT, PREV, samples=20, distance=distance, view=view)


def arch2(Q, w, h, grow=0.0):
    """Inside of a pointed arch, w half wide and h high, seen from the front."""
    x, y = np.abs(Q[:, 0]), Q[:, 1]
    spring = h - w * 1.15
    lower = x - w
    r = w * 1.45
    top = np.hypot(x + (r - w), np.maximum(y - spring, 0)) - r
    return np.where(y < spring, lower, top) - grow


if want("door_desert"):
    span((-2.0, -0.2, -0.6), (2.0, 4.2, 1.4))

    def surround(Q):
        m = sym(Q)
        d = smax(smax(arch2(Q, 0.86, 2.55, 0.42), -Q[:, 1], 0.05), np.abs(Q[:, 2] - 0.02) - 0.26, 0.06)
        d = smax(d, -smax(arch2(Q, 0.86, 2.55), np.abs(Q[:, 2] - 0.3) - 0.42, 0.03), 0.03)
        a = arch2(Q, 0.86, 2.55)
        d = d + 0.022 * np.cos((np.abs(Q[:, 0]) * 0.6 + Q[:, 1]) * 17) * np.exp(-((a - 0.21) / 0.07) ** 2)
        foot = box(m, (1.12, 0.20, 0.06), (0.30, 0.22, 0.32), 0.08)
        step_ = np.minimum(box(Q, (0, 0.05, 0.42), (1.28, 0.08, 0.42), 0.05), box(Q, (0, -0.02, 0.72), (1.52, 0.09, 0.46), 0.05))
        key = box(Q, (0, 2.98, 0.14), (0.20, 0.26, 0.20), 0.07)
        return smin(np.minimum(np.minimum(d, step_), key), foot, 0.05) + 0.012 * noise(Q, 5.0)

    def leaves(Q):
        d = smax(smax(arch2(Q, 0.86, 2.55, 0.02), -Q[:, 1] + 0.10, 0.02), np.abs(Q[:, 2] - 0.03) - 0.055, 0.02)
        d = groove(d, np.abs(((Q[:, 0]) / 0.215) % 1.0 - 0.5) * 0.215 * -1 + 0.1075, 0.010, 0.022)
        rails = smax(smax(np.minimum(np.minimum(np.abs(Q[:, 1] - 0.45), np.abs(Q[:, 1] - 1.25)), np.abs(Q[:, 1] - 2.0)) - 0.075, arch2(Q, 0.86, 2.55), 0.01), np.abs(Q[:, 2] - 0.09) - 0.045, 0.015)
        return groove(np.minimum(d, rails), Q[:, 0], 0.012, 0.04)

    def brass(Q):
        m = sym(Q)
        rings = hoop(m, (0.17, 1.22, 0.175), (0.2, 0, 1), 0.085, 0.017)
        nails = np.min(np.stack([ell(m, (x, y, 0.140), (0.032, 0.032, 0.026)) for x in (0.18, 0.42, 0.66) for y in (0.45, 1.25, 2.0) if not (x == 0.66 and y == 2.0)]), axis=0)
        lamp_ = np.minimum(chain(Q, [(1.34, 2.55, 0.2), (1.34, 2.72, 0.42), (1.34, 2.60, 0.58)], [0.025] * 3, 0.02), np.minimum(lathe([(0.0, 0.03), (0.02, 0.12), (0.05, 0.12), (0.10, 0.02)], 0)(np.stack([Q[:, 0] - 1.34, Q[:, 2] - 0.58, Q[:, 1] - 2.48], axis=1)), hoop(Q, (1.34, 2.20, 0.58), Y, 0.09, 0.02)))
        bars = np.min(np.stack([cap(Q, (1.34 + 0.095 * math.cos(a), 2.2, 0.58 + 0.095 * math.sin(a)), (1.34 + 0.095 * math.cos(a), 2.5, 0.58 + 0.095 * math.sin(a)), 0.010) for a in (0.8, 2.4, 3.9, 5.5)]), axis=0)
        return np.min(np.stack([rings, nails, lamp_, bars]), axis=0)
    go("door_desert", [piece("plaster_clay", surround, 4200, 0.032, 0.12), piece("planks_wood", leaves, 2600, 0.024, 0.1), piece("brass_gold", brass, 2600, 0.017, 0.07), piece("glow_warm", lambda Q: ell(Q, (1.34, 2.34, 0.58), (0.062, 0.10, 0.062)), 200, 0.02, 0.06),
                       piece("paint_accent", lambda Q: smax(smax(np.abs(arch2(Q, 0.86, 2.55) - 0.36) - 0.035, -Q[:, 1] + 0.42, 0.02), np.abs(Q[:, 2] - 0.285) - 0.02, 0.01), 900, 0.02, 0.08)], ((0, 1.6, 0), 7.0, -28))

if want("window_desert"):
    span((-1.2, -0.4, -0.4), (1.2, 2.4, 0.9))

    def frame(Q):
        d = smax(smax(arch2(Q, 0.44, 1.42, 0.20), -Q[:, 1] - 0.02, 0.04), np.abs(Q[:, 2] - 0.02) - 0.17, 0.05)
        d = smax(d, -smax(smax(arch2(Q, 0.44, 1.42), 0.02 - Q[:, 1], 0.02), np.abs(Q[:, 2] - 0.2) - 0.3, 0.02), 0.02)
        sill = box(Q, (0, -0.08, 0.14), (0.78, 0.085, 0.24), 0.05)
        corb = np.min(np.stack([ell(sym(Q), (0.50, -0.22, 0.10), (0.11, 0.17, 0.17))]), axis=0)
        return smin(np.minimum(d, sill), corb, 0.05) + 0.008 * noise(Q, 7.0)

    def lattice(Q):
        a = (Q[:, 0] + Q[:, 1]) / 0.24
        b = (Q[:, 0] - Q[:, 1]) / 0.24
        bars = np.minimum(np.abs(a - np.round(a)), np.abs(b - np.round(b))) * 0.24 * 0.707 - 0.021
        d = smax(smax(smax(bars, arch2(Q, 0.44, 1.42, 0.01), 0.01), 0.03 - Q[:, 1], 0.01), np.abs(Q[:, 2] - 0.06) - 0.025, 0.008)
        rim = smax(smax(np.abs(arch2(Q, 0.44, 1.42) + 0.03) - 0.032, 0.0 - Q[:, 1], 0.01), np.abs(Q[:, 2] - 0.07) - 0.038, 0.01)
        return np.minimum(d, rim)
    go("window_desert", [piece("plaster_clay", frame, 1900, 0.026, 0.09), piece("planks_wood", lattice, 3400, 0.0145, 0.06), piece("glow_warm", lambda Q: smax(smax(arch2(Q, 0.44, 1.42), 0.02 - Q[:, 1], 0.01), np.abs(Q[:, 2] - 0.0) - 0.02, 0.01), 160, 0.028, 0.08)], ((0, 0.7, 0), 3.6, -28), 0.2)

if want("dome_desert"):
    # one metre across its waist: scaled to each house
    span((-1.5, -0.4, -1.5), (1.5, 2.4, 1.5))

    def onion(Q):
        r, a = np.hypot(Q[:, 0], Q[:, 2]), np.arctan2(Q[:, 2], Q[:, 0])
        ys = [-0.05, 0.10, 0.35, 0.62, 0.88, 1.08, 1.26, 1.45]
        R = np.interp(Q[:, 1], ys, [0.90, 1.0, 1.04, 0.93, 0.66, 0.36, 0.15, 0.04])
        return smax((r - R + 0.050 * np.abs(np.sin(a * 6)) ** 0.7 * np.clip(R, 0, 1)) * 0.75, np.maximum(-0.05 - Q[:, 1], Q[:, 1] - 1.45), 0.02)

    def gold(Q):
        drum = np.minimum(hoop(Q, (0, 0.0, 0), Y, 0.985, 0.055, 0.075), hoop(Q, (0, 1.22, 0), Y, 0.155, 0.035, 0.04))
        fin = np.min(np.stack([ball(Q, (0, 1.50, 0), 0.085), ball(Q, (0, 1.66, 0), 0.055), cap(Q, (0, 1.4, 0), (0, 1.76, 0), 0.025, 0.018)]), axis=0)
        sun = np.min(np.stack([hoop(Q, (0, 1.88, 0), Z, 0.095, 0.022, 0.022)] + [cap(Q, (0.11 * math.cos(a), 1.88 + 0.11 * math.sin(a), 0), (0.185 * math.cos(a), 1.88 + 0.185 * math.sin(a), 0), 0.017, 0.005) for a in np.linspace(0, 2 * math.pi, 9)[:-1]]), axis=0)
        return np.min(np.stack([drum, fin, sun]), axis=0)
    go("dome_desert", [piece("paint_accent", onion, 3200, 0.034, 0.12), piece("brass_gold", gold, 1500, 0.02, 0.08)], ((0, 0.8, 0), 5.0, -28), 0.4)

if want("door_forge"):
    span((-1.8, -0.2, -0.5), (1.8, 3.9, 1.3))

    def hatch(Q):
        d = box(Q, (0, 1.32, 0.06), (0.78, 1.18, 0.09), 0.08)
        d = groove(groove(d, np.abs(box(Q, (0, 1.32, 0.0), (0.58, 0.98, 2.0), 0.05)), 0.018, 0.028), Q[:, 1] - 1.32, 0.016, 0.022)
        return smax(d, -disc(Q, (0, 1.95, 0.16), Z, 0.20, 0.06, 0.02), 0.012)

    def iron(Q):
        m = sym(Q)
        fr = smax(box(Q, (0, 1.36, 0.02), (1.04, 1.42, 0.20), 0.13), -box(Q, (0, 1.32, 0.2), (0.79, 1.20, 0.5), 0.09), 0.03)
        hinges = np.min(np.stack([cap(Q, (-0.86, y - 0.12, 0.20), (-0.86, y + 0.12, 0.20), 0.065) for y in (0.6, 2.05)]), axis=0)
        wheel = np.minimum(hoop(Q, (0.0, 1.12, 0.26), Z, 0.215, 0.032), np.min(np.stack([cap(Q, (0, 1.12, 0.25), (0.215 * math.cos(a), 1.12 + 0.215 * math.sin(a), 0.26), 0.020) for a in (0.5, 2.6, 4.7)]), axis=0))
        hub = cap(Q, (0, 1.12, 0.1), (0, 1.12, 0.30), 0.052)
        hood = smax(np.abs(ell(Q, (0, 2.90, 0.16), (1.16, 0.34, 0.62))) - 0.035, 2.86 - Q[:, 1], 0.02)
        port = hoop(Q, (0, 1.95, 0.155), Z, 0.205, 0.038)
        rv = studs([(0.92, y, 0.215) for y in (0.25, 0.75, 1.32, 1.9, 2.4)] + [(0.45, 2.66, 0.215)], 0.042)(Q)
        step_ = box(Q, (0, 0.02, 0.45), (1.1, 0.07, 0.42), 0.04) + 0.012 * np.sign(np.sin(Q[:, 0] * 26))
        return np.min(np.stack([fr, hinges, wheel, hub, hood, port, rv, step_]), axis=0)

    def hazard(Q):
        band = smax(box(Q, (0, 1.36, 0.02), (1.04, 1.42, 0.20), 0.13) - 0.012, -box(Q, (0, 1.32, 0.2), (0.93, 1.33, 0.9), 0.09), 0.01)
        stripes = np.abs(((Q[:, 0] + Q[:, 1]) / 0.44) % 1.0 - 0.5) * 0.44 - 0.11
        return smax(band, np.maximum(stripes, 0.15 - Q[:, 2]), 0.008)
    go("door_forge", [piece("paint_accent", hatch, 1500, 0.024, 0.09), piece("metal_iron", iron, 5200, 0.021, 0.08), piece("paint_krell", hazard, 1100, 0.021, 0.08), piece("glow_cool", lambda Q: disc(Q, (0, 1.95, 0.125), Z, 0.19, 0.02, 0.005), 120, 0.025, 0.08), piece("glow_warm", lambda Q: box(Q, (0, 2.87, 0.42), (0.62, 0.035, 0.10), 0.03), 160, 0.025, 0.08)], ((0, 1.5, 0), 7.0, -28))

if want("window_forge"):
    span((-0.9, -0.9, -0.3), (0.9, 0.9, 0.6))
    go("window_forge", [piece("metal_iron", lambda Q: np.min(np.stack([hoop(Q, (0, 0, 0.05), Z, 0.43, 0.085, 0.11), cap(Q, (0, -0.42, 0.09), (0, 0.42, 0.09), 0.028), cap(Q, (-0.42, 0, 0.09), (0.42, 0, 0.09), 0.028), smax(np.abs(ell(Q, (0, 0.10, 0.10), (0.60, 0.56, 0.34))) - 0.022, 0.38 - Q[:, 1], 0.01)]), axis=0), 1700, 0.018, 0.07),
                        piece("brass_gold", lambda Q: np.min(np.stack([ball(Q, (0.43 * math.cos(a), 0.43 * math.sin(a), 0.155), 0.028) for a in np.linspace(0, 2 * math.pi, 9)[:-1]]), axis=0), 500, 0.014, 0.05), piece("glow_cool", lambda Q: disc(Q, (0, 0, 0.03), Z, 0.40, 0.02, 0.005), 160, 0.03, 0.08)], ((0, 0, 0), 2.6, -28), 0.15)

if want("roof_forge"):
    span((-2.6, -0.3, -2.0), (2.6, 4.2, 2.0))

    def stacks(Q):
        a = cap(Q, (1.2, 0, -0.5), (1.2, 2.6, -0.5), 0.42)
        a = smax(np.minimum(a, smax(cap(Q, (1.2, 2.4, -0.5), (1.2, 3.1, -0.5), 0.50, 0.62), Q[:, 1] - 3.05, 0.05)), -cap(Q, (1.2, 2.5, -0.5), (1.2, 4.0, -0.5), 0.36), 0.04)
        b = smax(cap(Q, (0.2, 0, -0.8), (0.2, 1.9, -0.8), 0.28), -cap(Q, (0.2, 1.5, -0.8), (0.2, 3, -0.8), 0.20), 0.03)
        b = smax(b, Q[:, 1] - np.where(Q[:, 0] > 0.7, 9.0, 2.05), 0.03)
        pipe = chain(Q, [(-0.6, 0.55, 0.5), (0.3, 0.62, 0.35), (1.2, 0.9, 0.0), (1.2, 1.1, -0.4)], [0.13] * 4, 0.05)
        return np.min(np.stack([a, b, pipe]), axis=0)

    def iron(Q):
        t = cap(Q, (-1.55, 0.62, 0.45), (-0.55, 0.62, 0.45), 0.52)
        t = groove(t, np.abs(Q[:, 0] + 1.05) - 0.32, 0.03, 0.045)
        legs = np.min(np.stack([cap(Q, (x, -0.1, z), (x, 0.4, 0.45), 0.055) for x in (-1.45, -0.65) for z in (0.15, 0.75)]), axis=0)
        rings = np.min(np.stack([hoop(Q, (1.2, y, -0.5), Y, 0.43, 0.06, 0.08) for y in (0.35, 1.3, 2.25)]), axis=0)
        vent = np.minimum(box(Q, (-0.95, 0.30, -0.95), (0.55, 0.36, 0.45), 0.08), box(Q, (-0.95, 0.74, -0.95), (0.66, 0.05, 0.56), 0.03)) + 0.02 * np.sign(np.sin(Q[:, 1] * 38)) * (np.abs(Q[:, 1] - 0.32) < 0.24)
        return np.min(np.stack([t, legs, rings, vent, ball(Q, (-1.05, 1.18, 0.45), 0.10)]), axis=0)
    go("roof_forge", [piece("rust_pipe", stacks, 2600, 0.05, 0.16), piece("metal_iron", iron, 3600, 0.042, 0.14), piece("glow_red", lambda Q: ball(Q, (1.2, 3.2, -1.08), 0.07), 100, 0.03, 0.08)], ((0, 1.4, 0), 9.0, -28), 0.6)

if want("hut_krell"):
    span((-3.8, -0.2, -2.9), (3.8, 5.6, 3.2))

    def walls(Q):
        d = box(Q, (0, 1.55, 0), (2.95, 1.55, 1.95), 0.16)
        for x in (-1.0, 0.45, 1.9, -2.3):
            d = groove(d, Q[:, 0] - x, 0.03, 0.05)
        d = groove(groove(d, Q[:, 1] - 2.35, 0.03, 0.05), Q[:, 2], 0.03, 0.05)
        d = smax(d, -box(Q, (-1.5, 1.15, 2.1), (0.66, 1.12, 0.30), 0.10), 0.04)
        return smax(d, -box(Q, (1.25, 1.95, 2.1), (0.92, 0.40, 0.22), 0.10), 0.04)

    def yellow(Q):
        m = sym(Q)
        roof = smax(box(Q, (0, 3.22, 0), (3.20, 0.22, 2.22), 0.12), -box(Q, (0, 3.45, 0), (2.7, 0.2, 1.75), 0.1), 0.04)
        posts = np.min(np.stack([box(m, (2.92, 1.55, z), (0.17, 1.58, 0.17), 0.07) for z in (1.92, -1.92)]), axis=0)
        fr = smax(box(Q, (-1.5, 1.20, 1.98), (0.84, 1.26, 0.13), 0.09), -box(Q, (-1.5, 1.12, 2.0), (0.66, 1.12, 0.5), 0.09), 0.02)
        return np.min(np.stack([roof, posts, fr]), axis=0)

    def iron(Q):
        door = groove(groove(box(Q, (-1.5, 1.12, 1.86), (0.68, 1.12, 0.06), 0.03), Q[:, 0] + 1.5, 0.02, 0.05), np.abs(Q[:, 1] - 1.12) - 0.55, 0.02, 0.03)
        fr = smax(box(Q, (1.25, 1.95, 1.98), (1.06, 0.54, 0.12), 0.08), -box(Q, (1.25, 1.95, 2.0), (0.90, 0.38, 0.5), 0.08), 0.02)
        bars = np.min(np.stack([cap(Q, (1.25 + x, 1.55, 2.03), (1.25 + x, 2.35, 2.03), 0.035) for x in (-0.45, 0.0, 0.45)]), axis=0)
        unit = groove(np.minimum(box(Q, (1.6, 3.85, -0.6), (0.75, 0.42, 0.65), 0.10), disc(Q, (1.6, 4.28, -0.6), Y, 0.42, 0.10, 0.04)), Q[:, 1] - 3.75, 0.03, 0.05)
        mast = np.minimum(cap(Q, (-2.2, 3.3, -1.2), (-2.2, 5.2, -1.2), 0.055, 0.03), np.min(np.stack([cap(Q, (-2.2 - 0.34 * k, 4.4 + 0.25 * k, -1.2), (-2.2 + 0.34 * k, 4.4 + 0.25 * k, -1.2), 0.022) for k in (1, 2)]), axis=0))
        side = np.min(np.stack([box(Q, (3.02, 1.45, -0.7), (0.14, 0.62, 0.52), 0.06), chain(Q, [(3.08, 2.0, -0.4), (3.14, 2.6, -0.2), (3.05, 3.05, 0.2)], [0.06] * 3, 0.03), cap(Q, (-3.05, 0.3, 0.9), (-3.05, 2.7, 0.9), 0.11), cap(Q, (-3.05, 0.3, 0.55), (-3.05, 2.7, 0.55), 0.08)]), axis=0)
        rv = studs([(2.92, y, 2.10) for y in (0.4, 1.2, 2.0, 2.75)], 0.05)(Q)
        return np.min(np.stack([door, fr, bars, unit, mast, side, rv]), axis=0)
    go("hut_krell", [piece("plates_steel", walls, 3200, 0.06, 0.2), piece("paint_krell", yellow, 3000, 0.05, 0.18), piece("metal_iron", iron, 5200, 0.038, 0.14), piece("glow_warm", lambda Q: np.minimum(box(Q, (1.25, 1.95, 1.86), (0.90, 0.38, 0.03), 0.02), box(Q, (-1.5, 2.56, 2.12), (0.45, 0.05, 0.05), 0.03)), 200, 0.045, 0.14), piece("glow_red", lambda Q: ball(Q, (-2.2, 5.28, -1.2), 0.085), 100, 0.035, 0.1)], ((0, 2.0, 0), 13.0, -28), 0.6)

if want("door_krell"):
    # a blast door for Krell bunkers: 2.6 wide, 3 high, in two leaves with a chevron across them
    span((-2.0, -0.2, -0.5), (2.0, 3.9, 1.0))

    def leaves(Q):
        d = box(Q, (0, 1.42, 0.03), (1.05, 1.36, 0.10), 0.04)
        zig = Q[:, 0] - 0.14 * np.sign(np.sin(Q[:, 1] * 2.3))
        d = groove(d, zig, 0.016, 0.06)
        for y in (0.62, 2.22):
            d = groove(d, np.where(np.abs(Q[:, 0]) > 0.22, np.abs(Q[:, 1] - y), 9.0), 0.014, 0.03)
        return smax(d, -np.minimum(box(sym(Q), (0.62, 1.42, 0.16), (0.26, 0.42, 0.06), 0.04), box(sym(Q), (0.62, 2.52, 0.16), (0.24, 0.09, 0.06), 0.03)), 0.015)

    def frame(Q):
        m = sym(Q)
        fr = smax(box(Q, (0, 1.52, 0.06), (1.42, 1.66, 0.24), 0.10), -box(Q, (0, 1.40, 0.2), (1.06, 1.42, 0.6), 0.06), 0.03)
        hood = box(Q, (0, 3.20, 0.24), (1.50, 0.13, 0.44), 0.05)
        piston = np.min(np.stack([cap(m, (1.24, 0.35, 0.34), (1.24, 1.55, 0.34), 0.075), cap(m, (1.24, 1.5, 0.34), (1.24, 2.55, 0.34), 0.042), box(m, (1.24, 2.62, 0.30), (0.12, 0.10, 0.12), 0.03)]), axis=0)
        rv = studs([(1.24, 0.16, 0.30), (1.24, 2.92, 0.30), (0.7, 3.0, 0.30), (0.0, 3.0, 0.30)], 0.045)(Q)
        return np.min(np.stack([fr, hood, piston, rv, box(Q, (0, 0.02, 0.45), (1.30, 0.06, 0.38), 0.03)]), axis=0)

    def yellow(Q):
        m = sym(Q)
        chev = np.abs(Q[:, 1] - 1.02 - 0.55 * np.abs(Q[:, 0])) - 0.10
        d = smax(np.abs(box(Q, (0, 1.42, 0.03), (1.05, 1.36, 0.10), 0.04) - 0.012) - 0.032, np.maximum(chev, 0.05 - Q[:, 2]), 0.006)
        edge = smax(np.abs(box(Q, (0, 1.52, 0.06), (1.42, 1.66, 0.24), 0.10)) - 0.016, np.maximum(np.abs(((Q[:, 0] + Q[:, 1]) / 0.42) % 1.0 - 0.5) * 0.42 - 0.105, np.maximum(0.18 - Q[:, 2], 1.10 - np.abs(Q[:, 0]))), 0.006)
        return np.minimum(d, edge)
    go("door_krell", [piece("plates_steel", leaves, 1500, 0.028, 0.1), piece("metal_iron", frame, 3000, 0.026, 0.1), piece("paint_krell", yellow, 2200, 0.022, 0.08), piece("glow_red", lambda Q: np.minimum(box(Q, (0, 3.20, 0.68), (0.55, 0.045, 0.03), 0.02), box(Q, (1.24, 1.0, 0.0), (0.01, 0.01, 0.01), 0.0)), 80, 0.02, 0.08), piece("glow_cool", lambda Q: box(sym(Q), (0.62, 2.52, 0.10), (0.24, 0.09, 0.03), 0.02), 120, 0.024, 0.08)], ((0, 1.6, 0), 8.0, -28))

if want("krell_pylon"):
    # a power pylon: braced steel legs, stacked coils and a caged bulb, 5.6 high
    span((-1.5, -0.3, -1.5), (1.5, 6.4, 1.5))

    def iron(Q):
        m = np.stack([np.abs(Q[:, 0]), Q[:, 1], np.abs(Q[:, 2])], axis=1)
        legs = cap(m, (0.78, 0.0, 0.78), (0.40, 3.9, 0.40), 0.10)
        br = np.min(np.stack([cap(m, (0.74 - 0.095 * y, y, 0), (0.74 - 0.095 * y, y, 0.74 - 0.095 * y), 0.055) for y in (0.9, 2.1, 3.3)] + [cap(m, (0, y, 0.74 - 0.095 * y), (0.74 - 0.095 * y, y, 0.74 - 0.095 * y), 0.055) for y in (0.9, 2.1, 3.3)]), axis=0)
        core = np.minimum(cap(Q, (0, 0.2, 0), (0, 4.5, 0), 0.20), np.min(np.stack([hoop(Q, (0, 1.0 + 0.42 * k, 0), Y, 0.33, 0.085, 0.10) for k in range(7)]), axis=0))
        cage = np.min(np.stack([chain(Q, [(0.30 * math.cos(a), 4.40, 0.30 * math.sin(a)), (0.62 * math.cos(a), 4.85, 0.62 * math.sin(a)), (0.58 * math.cos(a), 5.40, 0.58 * math.sin(a)), (0.12 * math.cos(a), 5.80, 0.12 * math.sin(a))], [0.05] * 4, 0.02) for a in (0.0, 1.571, 3.142, 4.712)]), axis=0)
        return np.min(np.stack([legs, br, core, cage, box(Q, (0, 4.2, 0), (0.55, 0.16, 0.55), 0.06), ball(Q, (0, 5.86, 0), 0.13)]), axis=0)
    go("krell_pylon", [piece("metal_iron", iron, 5200, 0.042, 0.15), piece("paint_krell", lambda Q: np.min(np.stack([box(Q, (0, 0.10, 0), (1.05, 0.16, 1.05), 0.06), box(Q, (0, 4.44, 0), (0.60, 0.09, 0.60), 0.04), box(np.stack([np.abs(Q[:, 0]), Q[:, 1], np.abs(Q[:, 2])], axis=1), (0.77, 0.42, 0.77), (0.17, 0.26, 0.17), 0.05)]), axis=0), 700, 0.045, 0.15), piece("glow_cool", lambda Q: ball(Q, (0, 5.10, 0), 0.38), 260, 0.06, 0.12)], ((0, 2.9, 0), 13.0, -28))

if want("sky_tower"):
    # Port Halcyon's far districts: a stepped tower with fins, a crown and lit windows, 1 wide and 4 high, to be scaled up
    span((-0.75, -0.05, -0.75), (0.75, 4.9, 0.75))

    def sq(Q):
        return np.stack([np.abs(Q[:, 0]), Q[:, 1], np.abs(Q[:, 2])], axis=1)

    def shell(Q):
        m = sq(Q)
        d = np.min(np.stack([box(Q, (0, y, 0), (w, h, w), 0.03) for w, y, h in ((0.50, 0.95, 0.98), (0.42, 2.45, 0.60), (0.33, 3.30, 0.42), (0.22, 3.80, 0.22))]), axis=0)
        k = lambda v, n, w: np.abs(v / w * n - np.round(v / w * n)) * w / n
        fins = np.full(len(Q), 1e9)
        for w, y0, y1 in ((0.50, 0.0, 2.02), (0.42, 1.9, 3.12), (0.33, 3.0, 3.78)):
            a = np.maximum(np.maximum(k(m[:, 0], 2, w * 0.86) - 0.022, m[:, 0] - w * 0.90), np.abs(m[:, 2] - w - 0.012) - 0.022)
            b = np.maximum(np.maximum(k(m[:, 2], 2, w * 0.86) - 0.022, m[:, 2] - w * 0.90), np.abs(m[:, 0] - w - 0.012) - 0.022)
            fins = np.minimum(fins, np.maximum(np.minimum(a, b), np.maximum(y0 - Q[:, 1], Q[:, 1] - y1)))
        return np.minimum(d, fins)

    def gold(Q):
        d = np.min(np.stack([smax(np.abs(box(Q, (0, y, 0), (w, 0.03, w), 0.012)) - 0.004, -9 - Q[:, 1], 0.01) for w, y in ((0.535, 1.95), (0.455, 3.07), (0.36, 3.74), (0.25, 4.03))]), axis=0)
        return np.minimum(d, np.minimum(cap(Q, (0, 4.0, 0), (0, 4.78, 0), 0.035, 0.006), ball(Q, (0, 4.36, 0), 0.07)))

    def windows(Q):
        m = sq(Q)
        d = np.full(len(Q), 1e9)
        for w, y0, y1 in ((0.50, 0.18, 1.80), (0.42, 2.10, 2.95), (0.33, 3.15, 3.62)):
            row = np.abs(Q[:, 1] / 0.52 - np.round(Q[:, 1] / 0.52)) * 0.52 - 0.215
            f = lambda u, v: np.maximum(np.maximum(np.abs(np.abs(u / (w * 0.43) - np.round(u / (w * 0.43))) - 0.5) * w * 0.43 - 0.066, u - w * 0.86), np.abs(v - w) - 0.016)
            d = np.minimum(d, np.maximum(np.maximum(np.minimum(f(m[:, 0], m[:, 2]), f(m[:, 2], m[:, 0])), row), np.maximum(y0 - Q[:, 1], Q[:, 1] - y1)))
        return d
    go("sky_tower", [piece("plates_steel", shell, 1500, 0.024, 0.09), piece("brass_gold", gold, 500, 0.016, 0.06), piece("glow_warm", windows, 2200, 0.0145, 0.05), piece("glow_cool", lambda Q: ell(Q, (0, 4.12, 0), (0.14, 0.09, 0.14)), 120, 0.024, 0.06)], ((0, 2.3, 0), 9.5, -30), 0.3)
