"""Builds Pip from the character sheet: ivory plates over brass joints, one huge glass eye, swept ear fins, a wire antenna and a
back unit that throws out orange sail-wings. Exported as separate hinged parts (assets/models/pip.glb): each part's origin is
its joint and each hangs from the part before it, so pip.gd can bend knees and elbows.

Run:  python pip.py <out_dir> [preview_dir]      (needs bpy, numpy and scikit-image)
"""
import math
import os
import sys

import bpy  # noqa: F401  (must come before mathutils)
import numpy as np
from mathutils import Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from common import *  # noqa: E402,F403
import sculpt  # noqa: E402
from sculpt import V, ball, blade, box, cap, chain, disc, ell, hoop, join_all, mirror, noise, points, smax, smin, solid, step  # noqa: E402

OUT = sys.argv[1] if len(sys.argv) > 1 else "."
PREV = sys.argv[2] if len(sys.argv) > 2 else ""

reset()
material("ivory", (0.80, 0.70, 0.52), 0.4, 0.1)
material("brass", (0.62, 0.40, 0.14), 0.32, 0.85)
material("bronze", (0.24, 0.13, 0.06), 0.4, 0.75)
material("dark", (0.05, 0.05, 0.06), 0.5, 0.4)
material("eye", (0.02, 0.05, 0.07), 0.08, 0.2)
material("cyan", (0.35, 0.95, 1.0), 0.2, 0.0, 4.0)
material("cloth", (0.9, 0.34, 0.05), 0.7)
material("cloth2", (0.95, 0.55, 0.18), 0.7)

R = 0.2
made = {}


def side(P, s):
    Q = P.copy()
    Q[:, 0] *= s
    return Q


def part(name, pivot, pieces, parent=None):
    """pieces: (field, low corner, high corner, cell, triangles, material)."""
    obs = [solid("%s_%d" % (name, i), *p) for i, p in enumerate(pieces) if callable(p[0])] + [p[0] for p in pieces if not callable(p[0])]
    ob = join(obs, name)
    return hang(ob, name, pivot, parent)


def hang(ob, name, pivot, parent):
    made[name] = [ob, V(*pivot), parent]
    return ob


# ------------------------------------------------------------ head
B = (V(-0.36, -0.30, -0.26), V(0.36, 0.42, 0.27))


def skull(P):
    m = mirror(P)
    d = ell(m, (0, 0.0, 0.0), (R, R * 0.98, R))
    # plates: a crown strip, cheek plates and a seam behind the eye ring
    d = d + 0.005 * np.exp(-((m[:, 0] - 0.062) / 0.005) ** 2) * step(-0.05, 0.02, m[:, 2])
    d = d + 0.005 * np.exp(-((m[:, 1] - 0.035) / 0.005) ** 2)
    d = d + 0.004 * np.exp(-((m[:, 2] + 0.075) / 0.005) ** 2) * step(0.0, 0.03, m[:, 1])
    return smax(d, -disc(m, (0, -0.2, 0), (0, 1, 0), 0.146, 0.10), 0.012)


def crown(P):
    m = mirror(P)
    strip = smax(ell(m, (0, 0, 0), (R + 0.007, R + 0.005, R + 0.007)), m[:, 0] - 0.036, 0.008)
    return smax(smax(strip, 0.02 - m[:, 2] - m[:, 1] * 0.25, 0.01), -disc(m, (0, -0.2, 0), (0, 1, 0), 0.15, 0.10), 0.01)


def rim(P):
    d = hoop(P, (0, -0.128, 0), (0, 1, 0), 0.158, 0.021, 0.034)
    d = smin(d, hoop(P, (0, -0.166, 0), (0, 1, 0), 0.146, 0.012), 0.012)
    a = np.arctan2(P[:, 2], P[:, 0])
    k = np.round(a / (math.pi / 5)) * (math.pi / 5)
    bolts = np.linalg.norm(P - np.stack([np.cos(k) * 0.176, np.full(len(P), -0.142), np.sin(k) * 0.176], axis=1), axis=1) - 0.0095
    return np.minimum(d, bolts)


def ears(P):
    m = mirror(P)
    d = disc(m, (0.203, 0.02, 0), (1, 0, 0), 0.066, 0.022, 0.01)
    d = np.minimum(d, disc(m, (0.226, 0.02, 0), (1, 0, 0), 0.036, 0.012, 0.007))
    f, _ = blade(m, [(0.205, 0.02, 0.012), (0.238, 0.13, 0.05), (0.262, 0.235, 0.105)], [0.062, 0.056, 0.008], [0.016, 0.012, 0.005], (0.15, -0.35, 1))
    g, _ = blade(m, [(0.205, 0.03, -0.03), (0.236, 0.12, -0.035), (0.252, 0.19, -0.02)], [0.04, 0.034, 0.006], [0.013, 0.010, 0.005], (0.15, -0.1, 1))
    return smin(d, np.minimum(f, g), 0.012)


def ear_hub(P):
    return disc(mirror(P), (0.241, 0.02, 0), (1, 0, 0), 0.02, 0.008, 0.005)


part("Pip_head", (0, 0, 0), [(skull, *B, 0.006, 3600, "ivory"), (crown, *B, 0.006, 700, "brass"), (rim, *B, 0.0055, 2400, "brass"), (ears, *B, 0.0055, 2200, "brass"), (ear_hub, *B, 0.005, 300, "cyan")])

# the glass: a shallow dome whose UVs run edge to edge for the eye shader
ev, ef = [], []
nr, na = 10, 36
for j in range(nr + 1):
    r = 0.145 * j / nr
    for i in range(na):
        a = 2 * math.pi * i / na
        ev.append(Vector((math.cos(a) * r, -0.128 - 0.045 * math.sqrt(max(0.0, 1 - (r / 0.146) ** 2)), math.sin(a) * r)))
for j in range(nr):
    for i in range(na):
        a, b = j * na + i, j * na + (i + 1) % na
        ef.append((a, b, b + na, a + na))
eye = make_obj("Pip_eye", ev, ef, "eye")
hang(eye, "Pip_eye", (0, 0, 0), "Pip_head")


def lid(P):
    d = np.abs(np.linalg.norm(P, axis=1) - (R + 0.016)) - 0.006
    n = V(0, -0.12, 1.0)
    d = smax(d, 0.092 - P @ n, 0.006)
    return d + 0.003 * np.exp(-((np.abs(P[:, 0]) - 0.07) / 0.004) ** 2)


part("Pip_lid", (0, 0, 0), [(lid, *B, 0.006, 1500, "brass")], "Pip_head")

AB = V(0.0, 0.035, R - 0.004)


def coil(P):
    d = disc(P, AB + V(0, 0, 0.004), (0, 0, 1), 0.034, 0.012, 0.006)
    for k in range(4):
        d = np.minimum(d, hoop(P, AB + V(0, 0.002 * k, 0.022 + 0.011 * k), (0, 0.15, 1), 0.016 - 0.0015 * k, 0.0052))
    return d


ant = (AB + V(-0.09, -0.08, -0.03), AB + V(0.09, 0.14, 0.36))
part("Pip_antenna", AB, [
    (lambda P: chain(P, [AB, AB + V(0, 0.012, 0.13), AB + V(0, 0.034, 0.25)], [0.0075, 0.0065, 0.006], 0.004), *ant, 0.004, 400, "dark"),
    (coil, *ant, 0.0042, 1100, "bronze"),
    (lambda P: smin(ball(P, AB + V(0, 0.04, 0.285), 0.036), disc(P, AB + V(0, 0.035, 0.252), (0, 0.2, 1), 0.018, 0.012, 0.004), 0.01), *ant, 0.005, 700, "brass")], "Pip_head")

# ------------------------------------------------------------ torso
NECK = V(0, 0.01, -0.19)
T = (V(-0.24, -0.20, -0.74), V(0.24, 0.27, -0.16))


def chest(P):
    m = mirror(P)
    d = smin(ell(m, (0, 0, -0.375), (0.122, 0.094, 0.095)), ball(m, (0.082, 0.004, -0.345), 0.066), 0.07)
    d = smin(d, ell(m, (0, -0.004, -0.455), (0.082, 0.072, 0.055)), 0.05)
    d = d + 0.005 * np.exp(-((m[:, 0] - 0.062) / 0.0045) ** 2) * step(-0.02, -0.05, m[:, 1]) + 0.005 * np.exp(-((m[:, 2] + 0.432) / 0.0045) ** 2)
    return smax(d, -box(m, (0, -0.105, -0.375), (0.037, 0.022, 0.033), 0.007), 0.006)


def hips_plate(P):
    m = mirror(P)
    d = smin(ell(m, (0, 0.0, -0.605), (0.082, 0.064, 0.05)), ball(m, (0.058, 0, -0.622), 0.04), 0.03)
    return smax(d, -(np.abs(m[:, 0] - 0.028) - 0.003) + 0.0 * d - 0.012, 0.006)


def brass_body(P):
    m = mirror(P)
    d = hoop(m, (0, 0.006, -0.272), (0, -0.1, 1), 0.064, 0.017, 0.013)
    d = np.minimum(d, hoop(m, (0, 0, -0.503), (0, 0, 1), 0.056, 0.012, 0.016))
    d = np.minimum(d, hoop(m, (0, 0, -0.565), (0, 0, 1), 0.058, 0.011, 0.013))
    d = np.minimum(d, disc(m, (0.128, 0.004, -0.338), (1, 0.0, 0.25), 0.042, 0.017, 0.008))
    d = np.minimum(d, disc(m, (0.088, 0.0, -0.625), (1, 0, 0), 0.034, 0.014, 0.007))
    frame = smax(box(m, (0, -0.094, -0.375), (0.047, 0.016, 0.043), 0.01), -box(m, (0, -0.105, -0.375), (0.033, 0.03, 0.029), 0.006), 0.004)
    return np.minimum(d, frame)


def core(P):
    m = mirror(P)
    neck = chain(m, [(0, 0.004, -0.15), (0, 0.006, -0.29)], [0.034, 0.038]) + 0.004 * np.sin(m[:, 2] * 330)
    waist = cap(m, (0, 0, -0.47), (0, 0, -0.60), 0.045) + 0.004 * np.sin(m[:, 2] * 300)
    pistons = cap(m, (0.05, 0.02, -0.255), (0.03, 0.03, -0.15), 0.009)
    return np.minimum(np.minimum(neck, waist), pistons)


def pack(P):
    m = mirror(P)
    d = box(m, (0, 0.135, -0.40), (0.074, 0.048, 0.118), 0.024)
    d = d + 0.005 * np.exp(-((m[:, 2] + 0.345) / 0.004) ** 2) + 0.005 * np.exp(-((m[:, 0] - 0.043) / 0.004) ** 2) * step(-0.36, -0.38, m[:, 2])
    return smin(d, cap(m, (0.05, 0.13, -0.285), (0.082, 0.145, -0.30), 0.03), 0.02)


def pack_trim(P):
    m = mirror(P)
    d = disc(m, (0.09, 0.15, -0.302), (0.8, 0.5, 0), 0.03, 0.017, 0.007)
    d = np.minimum(d, smax(np.abs(box(m, (0, 0.135, -0.40), (0.078, 0.052, 0.122), 0.026)) - 0.004, np.abs(m[:, 2] + 0.47) - 0.012, 0.004))
    for x in (0.036,):
        d = np.minimum(d, disc(m, (x, 0.13, -0.525), (0, 0.2, -1), 0.026, 0.018, 0.006))
    return d


part("Pip_torso", NECK, [
    (chest, *T, 0.0055, 2200, "ivory"), (hips_plate, *T, 0.0055, 900, "ivory"), (brass_body, *T, 0.005, 3000, "brass"), (core, *T, 0.005, 1700, "dark"), (pack, *T, 0.0055, 1300, "bronze"), (pack_trim, *T, 0.005, 1300, "brass"),
    (lambda P: np.minimum(box(mirror(P), (0, -0.094, -0.375), (0.034, 0.008, 0.030), 0.005), np.minimum(box(mirror(P), (0, 0.182, -0.405), (0.014, 0.007, 0.055), 0.005), disc(mirror(P), (0.036, 0.135, -0.54), (0, 0.2, -1), 0.018, 0.01, 0.004))), *T, 0.0045, 420, "cyan")])

# ------------------------------------------------------------ arms and legs, once per side
for s in (1, -1):
    t = "_r" if s > 0 else "_l"
    SH = V(0.158, 0.004, -0.345)
    EL = SH + V(0.022, 0.0, -0.165)
    WR = EL + V(0.006, -0.008, -0.158)
    lo, hi = V(0.10, -0.12, -0.92), V(0.30, 0.12, -0.27)
    if s < 0:
        lo, hi = V(-hi[0], lo[1], lo[2]), V(-lo[0], hi[1], hi[2])

    def on(f, s=s):
        return lambda P: f(side(P, s))

    def flip(p, s=s):
        return V(p[0] * s, p[1], p[2])

    part("Pip_arm" + t, flip(SH), [
        (on(lambda P: np.minimum(ball(P, SH, 0.041), hoop(P, SH + (EL - SH) * 0.36, EL - SH, 0.024, 0.008, 0.012))), lo, hi, 0.005, 1100, "brass"),
        (on(lambda P: chain(P, [SH, SH + (EL - SH) * 0.4, EL], [0.021, 0.024, 0.019], 0.01)), lo, hi, 0.005, 500, "bronze"),
        (on(lambda P: smax(ell(P, SH + V(0.012, 0, 0.012), (0.05, 0.05, 0.042)), -(P[:, 2] - SH[2] - 0.004), 0.006)), lo, hi, 0.005, 700, "ivory")], "Pip_torso")

    def gaunt(P):
        d = chain(P, [EL + (WR - EL) * 0.17, EL + (WR - EL) * 0.55, EL + (WR - EL) * 0.93], [0.030, 0.036, 0.029], 0.02)
        a = (P - EL) @ (WR - EL) / ((WR - EL) @ (WR - EL))
        return d + 0.004 * np.exp(-((a - 0.55) / 0.02) ** 2)

    part("Pip_fore" + t, flip(EL), [
        (on(lambda P: np.minimum(np.minimum(disc(P, EL, (1, 0, 0), 0.031, 0.024, 0.008), hoop(P, EL + (WR - EL) * 0.2, WR - EL, 0.031, 0.008, 0.012)), hoop(P, EL + (WR - EL) * 0.95, WR - EL, 0.029, 0.009, 0.013))), lo, hi, 0.005, 1300, "brass"),
        (on(gaunt), lo, hi, 0.005, 1000, "ivory")], "Pip_arm" + t)

    def hand(P):
        c = WR + V(0.0, -0.004, -0.045)
        d = smin(ball(P, WR, 0.021), box(P, c, (0.015, 0.033, 0.03), 0.013), 0.015)
        for k, off in enumerate((-0.024, 0.0, 0.024)):
            b = c + V(0, off, -0.028)
            L = (0.9, 1.05, 0.95)[k]
            d = np.minimum(d, chain(P, [b, b + V(-0.002, off * 0.12, -0.034 * L), b + V(-0.012, off * 0.15, -0.062 * L), b + V(-0.026, off * 0.12, -0.082 * L)], [0.0125, 0.0125, 0.011, 0.0095], 0.003))
        return np.minimum(d, chain(P, [c + V(-0.004, -0.03, 0.004), c + V(-0.012, -0.056, -0.018), c + V(-0.022, -0.06, -0.046)], [0.0135, 0.0125, 0.0105], 0.003))

    part("Pip_hand" + t, flip(WR), [(on(hand), lo, hi, 0.0045, 1500, "brass"),
         (on(lambda P: box(P, WR + V(0.0165, -0.004, -0.045), (0.005, 0.025, 0.021), 0.004)), lo, hi, 0.0045, 160, "ivory")], "Pip_fore" + t)

    HP = V(0.082, 0.0, -0.632)
    KN = HP + V(0.006, -0.008, -0.225)
    AN = KN + V(0.0, 0.012, -0.235)
    lo, hi = V(0.005, -0.22, -1.22), V(0.19, 0.12, -0.58)
    if s < 0:
        lo, hi = V(-hi[0], lo[1], lo[2]), V(-lo[0], hi[1], hi[2])

    def plate(a, b, r):
        def f(P):
            q = (P - a) @ (b - a) / ((b - a) @ (b - a))
            return chain(P, [a + (b - a) * h for h in (0.14, 0.42, 0.88)], r, 0.03) + 0.004 * np.exp(-((q - 0.62) / 0.018) ** 2)
        return f

    part("Pip_leg" + t, flip(HP), [
        (on(plate(HP, KN, [0.035, 0.0415, 0.030])), lo, hi, 0.0055, 1000, "ivory"),
        (on(lambda P: np.minimum(ball(P, HP, 0.036), hoop(P, HP + (KN - HP) * 0.9, KN - HP, 0.030, 0.008, 0.012))), lo, hi, 0.005, 900, "brass")], "Pip_torso")
    part("Pip_shin" + t, flip(KN), [
        (on(plate(KN, AN, [0.032, 0.0435, 0.029])), lo, hi, 0.0055, 1000, "ivory"),
        (on(lambda P: np.minimum(np.minimum(disc(P, KN, (1, 0, 0), 0.040, 0.031, 0.01), disc(P, KN, (1, 0, 0), 0.022, 0.038, 0.006)), hoop(P, KN + (AN - KN) * 0.95, AN - KN, 0.029, 0.009, 0.013))), lo, hi, 0.005, 1200, "brass")], "Pip_leg" + t)

    def shoe(P):
        d = smin(ell(P, AN + V(0, -0.058, -0.048), (0.052, 0.088, 0.036)), ball(P, AN + V(0, 0.012, -0.036), 0.041), 0.03)
        return smax(d, -(P[:, 2] - AN[2] + 0.074), 0.008)

    part("Pip_foot" + t, flip(AN), [
        (on(lambda P: smax(shoe(P), P[:, 1] - AN[1] + 0.005, 0.006)), lo, hi, 0.005, 700, "ivory"),
        (on(lambda P: np.minimum(np.minimum(smax(shoe(P) - 0.004, -(P[:, 1] - AN[1] - 0.004), 0.006), smax(shoe(P) - 0.005, np.abs(P[:, 2] - AN[2] + 0.07) - 0.008, 0.004)), ball(P, AN, 0.03))), lo, hi, 0.005, 1000, "brass")], "Pip_shin" + t)

# ------------------------------------------------------------ wings: an arm to the wrist, and a fan that folds from it


def G(x, y, z):
    return Vector((x, -z, y))


def panel(pa, pb, origin, mat, nu=7, nv=6, scallop=0.2, billow=0.03, back=Vector((0, 1, 0))):
    verts, faces = [], []
    for i in range(nu + 1):
        u = i / nu
        for j in range(nv + 1):
            vv = j / nv
            um = 1.0 - scallop * math.sin(math.pi * vv)
            pt = origin.lerp(pa.lerp(pb, vv), u * um)
            pt += back * (billow * math.sin(math.pi * vv) * math.sin(math.pi * min(1.0, u * um)))
            verts.append(pt)
    for i in range(nu):
        for j in range(nv):
            a = i * (nv + 1) + j
            faces.append((a, a + 1, a + nv + 2, a + nv + 1))
    return verts, faces, mat


for s in (1, -1):
    t = "_r" if s > 0 else "_l"
    root = G(0.095 * s, -0.302, -0.155)
    wrist = root + G(0.52 * s, 0.30, -0.05)
    elbow = root.lerp(wrist, 0.5) + G(0, 0.07, -0.02)
    w = [(*tube([root, root.lerp(elbow, 0.5) + G(0, 0.012, 0), elbow], [(0.021, 0.021), (0.024, 0.024), (0.018, 0.018)], 12), "bronze"),
         (*tube([elbow, elbow.lerp(wrist, 0.5) + G(0, 0.01, 0), wrist], [(0.017, 0.017), (0.02, 0.02), (0.014, 0.014)], 12), "bronze"),
         (*ellipsoid(root, (0.032, 0.032, 0.032), 14, 10), "brass"), (*ellipsoid(elbow, (0.030, 0.030, 0.030), 14, 10), "brass")]
    fan = [(*ellipsoid(wrist, (0.032, 0.032, 0.032), 14, 10), "brass"), (*tube([wrist, wrist + G(0.03 * s, 0.05, 0), wrist + G(0.035 * s, 0.10, 0)], [(0.012, 0.012), (0.009, 0.009), (0.003, 0.003)], 8), "brass")]
    tips = []
    for ad, L in [(-58, 0.60), (-28, 0.66), (2, 0.66), (32, 0.60), (60, 0.50)]:
        a = math.radians(ad)
        d = G(math.sin(a) * s, -math.cos(a), -0.08).normalized()
        tip = wrist + d * L
        tips.append(tip)
        mid = wrist + d * L * 0.5 + G(0.02 * s, 0.02, 0)
        fan.append((*tube([wrist, mid, tip], [(0.013, 0.013), (0.010, 0.010), (0.004, 0.004)], 8), "bronze"))
        fan.append((*ellipsoid(mid, (0.015, 0.015, 0.015), 8, 6), "brass"))
        fan.append((*ellipsoid(tip, (0.011, 0.011, 0.011), 8, 6), "brass"))
    for k in range(len(tips) - 1):
        fan.append(panel(tips[k], tips[k + 1], wrist, "cloth" if k % 2 == 0 else "cloth2", back=G(0, 0, -1), scallop=0.16))
    w.append(panel(root + G(0.01 * s, -0.10, 0), tips[0], wrist, "cloth2", scallop=0.12, back=G(0, 0, -1)))
    hang(make_obj("Pip_wing" + t, *merge(*w)), "Pip_wing" + t, tuple(root), "Pip_torso")
    hang(make_obj("Pip_fan" + t, *merge(*fan)), "Pip_fan" + t, tuple(wrist), "Pip_wing" + t)

# ------------------------------------------------------------ shading, colour data and hinges
bake_ao([m[0] for m in made.values()], samples=32, distance=0.12)
for name, (ob, pivot, parent) in made.items():
    p = points(ob)
    shade = sculpt.read_ao(ob)
    sculpt.colour(ob, shade, np.array(edge_mask(ob.data)), np.zeros(len(p)))
    if name == "Pip_eye":
        sculpt.set_uv(ob, np.stack([p[:, 0] / 0.29 + 0.5, p[:, 2] / 0.29 + 0.5], axis=1))
    else:
        sculpt.rest_uv(ob)

if PREV:
    os.makedirs(PREV, exist_ok=True)
    for n_, yaw in (("front", 0), ("side", -90), ("back", 180), ("q", -30)):
        preview(os.path.join(PREV, "pip_%s.png" % n_), target=Vector((0, 0, -0.42)), dist=3.4, yaw=yaw, height=0.1, res=(560, 640))

for name, (ob, pivot, parent) in made.items():
    ob.data.vertices.foreach_set("co", (points(ob) - pivot).astype(np.float32).ravel())
    ob.data.update()
for name, (ob, pivot, parent) in made.items():
    if parent:
        ob.parent = made[parent][0]
        ob.location = Vector(pivot - made[parent][1])
    else:
        ob.location = Vector(pivot)
export(os.path.join(OUT, "pip.glb"), [m[0] for m in made.values()])
print("PIP DONE", sum(len(m[0].data.vertices) for m in made.values()), "verts", sum(len(m[0].data.polygons) for m in made.values()), "faces")
