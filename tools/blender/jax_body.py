"""Jax's clothes and gear, sculpted from the character sheet: a cropped red jacket with a fleece collar and rolled sleeves, bare
speckled forearms, gloves that leave his fingertips free, a harness with a glowing chest unit, knee guards and huge metal boots.

Everything is described once for the right side and mirrored. build() returns {name: object}; jax.py weights and joins them.
"""
import numpy as np

from common import material
from sculpt import *  # noqa: F403

U = V(0.70711, 0.0, -0.70711)                 # the way the right arm hangs at rest
S = V(0.25, 0.0, 1.52)
E = S + U * 0.29 + V(0, -0.01, 0)
W = E + U * 0.26
FWD = V(0, -1, 0)
PN = V(-0.70711, 0.0, -0.70711)               # out of the palm
HIP, KNEE, ANKLE = V(0.12, 0.0, 0.92), V(0.15, -0.02, 0.52), V(0.185, 0.01, 0.15)
FOOT_X = 0.19

for n, c, r, m, e in (("shirt", (0.13, 0.13, 0.15), 0.85, 0, 0), ("jacket", (0.62, 0.12, 0.08), 0.6, 0, 0), ("jacket2", (0.42, 0.08, 0.06), 0.65, 0, 0),
                      ("trim", (0.9, 0.78, 0.6), 0.95, 0, 0), ("pants", (0.42, 0.10, 0.07), 0.8, 0, 0), ("leather", (0.26, 0.15, 0.09), 0.55, 0, 0),
                      ("glove", (0.17, 0.10, 0.07), 0.6, 0, 0), ("guard", (0.16, 0.14, 0.14), 0.5, 0.3, 0), ("steel", (0.5, 0.5, 0.54), 0.35, 0.8, 0),
                      ("dark", (0.07, 0.07, 0.08), 0.7, 0, 0), ("case", (0.78, 0.34, 0.07), 0.4, 0.2, 0), ("brass", (0.7, 0.5, 0.2), 0.35, 0.85, 0),
                      ("cyan", (0.2, 0.9, 1.0), 0.3, 0, 4)):
    material(n, c, r, m, e)


def torso(m):
    d = smin(ell(m, (0, 0.0, 1.43), (0.262, 0.168, 0.20)), ell(m, (0, 0.0, 1.13), (0.20, 0.142, 0.21)), 0.16)
    return smin(d, ball(m, (0.205, 0.0, 1.50), 0.098), 0.10)


def coat(m):
    """The jacket's outside, before the front is cut open."""
    fold = 0.006 * np.sin(m[:, 2] * 62 + 9 * m[:, 0] + 2.5 * noise(m, 9.0)) * step(1.36, 1.2, m[:, 2])
    fold = fold + 0.006 * noise(m, 14.0)
    body = torso(m) - 0.044 + fold
    arm = chain(m, [S + V(-0.03, 0, 0.01), S + U * 0.12, S + U * 0.26], [0.122, 0.118, 0.106], 0.03)
    a = (m - S) @ U
    arm = arm + 0.0075 * np.sin(a * 75 + 3 * noise(m, 10.0)) * step(0.10, 0.2, a)
    return smin(body, arm, 0.055)


def opening(m):
    w = 0.03 + 0.15 * step(1.18, 1.58, m[:, 2])
    return smax(m[:, 0] - w, m[:, 1] + 0.03, 0.02)


def jacket(P):
    m = mirror(P)
    d = smax(coat(m), 1.135 - m[:, 2] + 0.02 * step(0.0, -0.15, m[:, 1]), 0.012)
    d = smax(d, (m - S) @ U - 0.262, 0.012)
    d = smax(d, m[:, 2] - 1.625, 0.02)
    return smax(d, -opening(m), 0.016)


def hem(P):
    m = mirror(P)
    band = np.abs(m[:, 2] - 1.158 - 0.02 * step(0.0, -0.15, m[:, 1])) - 0.024
    d = smax(torso(m) - 0.05 + 0.002 * np.sin(np.arctan2(m[:, 1], m[:, 0]) * 60), band, 0.012)
    return smax(d, -opening(m) - 0.004, 0.012)


def pockets(P):
    m = mirror(P)
    flap = smax(np.abs(coat(m)) - 0.011, np.maximum(np.abs(m[:, 0] - 0.165) - 0.042, np.abs(m[:, 2] - 1.265) - 0.02), 0.008)
    return smax(flap, m[:, 1] + 0.02, 0.01)


def collar(P):
    m = mirror(P)
    pts = [(-0.02, 0.135, 1.60), (0.09, 0.125, 1.615), (0.165, 0.055, 1.625), (0.20, -0.045, 1.60), (0.192, -0.145, 1.54), (0.162, -0.212, 1.455), (0.105, -0.242, 1.345)]
    ups = [(0, 0.7, -0.7), (0.4, 0.6, -0.7), (0.8, 0.3, -0.5), (0.9, -0.1, -0.35), (0.92, -0.35, 0.0), (0.9, -0.3, 0.3)]
    d, _ = blade(m, pts, [0.07, 0.074, 0.08, 0.09, 0.096, 0.082, 0.024], [0.038, 0.040, 0.042, 0.040, 0.037, 0.032, 0.02], ups)
    return d - 0.006 - 0.0075 * np.abs(noise(P, 26.0)) - 0.004 * noise(P, 62.0)


def cuffs(P):
    m = mirror(P)
    return hoop(m, S + U * 0.262, U, 0.092, 0.034, 0.04) - 0.007 * noise(P, 40.0) - 0.003 * noise(P, 80.0)


def finger(k):
    """Knuckle, two joints and tip of finger k (0 to 2), curled as if round a handle."""
    off = (-0.052, 0.0, 0.052)[k]
    L = (0.92, 1.06, 0.98)[k]
    b = W + U * 0.15 + FWD * off + PN * 0.006
    return [b, b + U * 0.056 * L, b + U * 0.098 * L + PN * 0.036, b + U * 0.10 * L + PN * 0.085, b + U * 0.076 * L + PN * 0.112]


THUMB = [W + U * 0.062 + FWD * 0.052 + PN * 0.012, W + U * 0.095 + FWD * 0.092 + PN * 0.034, W + U * 0.128 + FWD * 0.088 + PN * 0.07, W + U * 0.136 + FWD * 0.062 + PN * 0.098]


def bare(P):
    """Forearms and fingertips: the skin that shows."""
    m = mirror(P)
    d = chain(m, [S + U * 0.24, E + U * 0.07, E + U * 0.17, W + U * 0.02], [0.066, 0.068, 0.058, 0.049], 0.04)
    for k in range(3):
        f = finger(k)
        d = np.minimum(d, chain(m, f[2:], [0.027, 0.0285, 0.031], 0.015))
    return np.minimum(d, chain(m, THUMB[1:], [0.028, 0.03, 0.032], 0.015))


def gloves(P):
    m = mirror(P)
    ax = [PN, U, FWD]
    palm = box(m, W + U * 0.095 + PN * 0.006, (0.043, 0.072, 0.079), 0.04, ax)
    for k in range(3):
        f = finger(k)
        g = smax(chain(m, f[:3], [0.036, 0.0355, 0.034], 0.02), (m - f[2]) @ ((f[2] - f[1]) / np.linalg.norm(f[2] - f[1])) - 0.004, 0.006)
        palm = smin(palm, g, 0.022)
    t = smax(cap(m, THUMB[0], THUMB[1], 0.04, 0.036), (m - THUMB[1]) @ ((THUMB[1] - THUMB[0]) / np.linalg.norm(THUMB[1] - THUMB[0])) - 0.012, 0.006)
    palm = smin(palm, t, 0.03)
    # a flared leather cuff with a rolled edge and a strap
    a = (m - W) @ U
    r = np.linalg.norm(m - W - a[:, None] * U, axis=1)
    cuff = smax(r - (0.064 - 0.30 * np.minimum(a, 0.0)), np.maximum(-a - 0.078, a - 0.05), 0.012)
    palm = smin(palm, cuff, 0.02)
    palm = smin(palm, hoop(m, W - U * 0.074, U, 0.080, 0.012), 0.008)
    return palm + 0.0035 * noise(m, 30.0)


def glove_trim(P):
    m = mirror(P)
    ax = [PN, U, FWD]
    d = hoop(m, W - U * 0.018, U, 0.066, 0.009, 0.017)
    pad = box(m, W + U * 0.10 - PN * 0.036, (0.013, 0.044, 0.052), 0.012, ax)
    d = np.minimum(d, pad)
    for k in range(3):
        d = np.minimum(d, ball(m, W + U * 0.155 + FWD * (-0.052, 0.0, 0.052)[k] - PN * 0.03, 0.018))
    return d


def shirt(P):
    m = mirror(P)
    d = smax(torso(m) - 0.006 + 0.003 * noise(m, 16.0), np.abs(m[:, 2] - 1.31) - 0.30, 0.02)
    return smin(d, hoop(m, (0, 0.012, 1.60), (0, -0.12, 1), 0.118, 0.022, 0.03), 0.04)


def pants(P):
    m = mirror(P)
    seat = ell(m, (0, 0.012, 0.965), (0.208, 0.158, 0.145))
    leg = chain(m, [(0.108, 0.0, 0.92), (0.135, -0.012, 0.70), KNEE, (0.172, 0.005, 0.355)], [0.138, 0.124, 0.112, 0.118], 0.05)
    z = m[:, 2]
    fold = 0.010 * np.sin(z * 88 + 7 * m[:, 1] + 3 * noise(m, 9.0)) * (np.exp(-((z - 0.41) / 0.07) ** 2) + 0.55 * np.exp(-((z - 0.63) / 0.05) ** 2) + 0.35 * np.exp(-((z - 0.86) / 0.06) ** 2))
    d = smin(seat, leg, 0.05) + fold + 0.004 * noise(m, 15.0)
    return smax(smax(d, z - 1.07, 0.02), 0.32 - z, 0.02)


def waist(m):
    return smin(ell(m, (0, 0.012, 0.965), (0.208, 0.158, 0.145)), ell(m, (0, 0.0, 1.13), (0.20, 0.142, 0.21)), 0.1)


def front_y(field, x, z):
    """Where a body's front surface is at a given x and height."""
    ys = np.linspace(-0.5, 0.0, 800)
    d = field(np.stack([np.full(800, x), ys, np.full(800, z)], axis=1))
    return ys[np.argmax(d < 0)]


def belt(P):
    m = mirror(P)
    d = smax(waist(m) - 0.026, np.abs(m[:, 2] - 1.045) - 0.03, 0.010)
    # pouches: a big one on the right hip, two small ones on the left, and a strap round the thigh
    right = box(P, (0.225, -0.035, 0.945), (0.042, 0.062, 0.082), 0.02)
    lid = box(P, (0.232, -0.035, 0.995), (0.044, 0.068, 0.034), 0.014)
    left = np.minimum(box(P, (-0.205, -0.10, 0.975), (0.036, 0.034, 0.055), 0.016), box(P, (-0.237, -0.005, 0.97), (0.034, 0.046, 0.06), 0.016))
    d = np.minimum(d, np.minimum(np.minimum(right, lid), left))
    thigh = np.minimum(hoop(P, (0.13, -0.01, 0.77), (0.1, 0, 1), 0.133, 0.009, 0.02), cap(P, (0.238, -0.03, 0.90), (0.258, -0.03, 0.77), 0.018))
    return np.minimum(d, thigh)


def harness(P):
    """Two straps over the shoulders and one across the chest, lying on the jacket."""
    m = mirror(P)
    lie = np.abs(torso(m) - 0.05) - 0.011
    z = m[:, 2]
    down = smax(lie, np.maximum(np.abs(m[:, 0] - 0.132 - 0.02 * step(1.3, 1.6, z)) - 0.025, 1.04 - z), 0.007)
    cross = smax(lie, np.maximum(np.maximum(np.abs(z - 1.30) - 0.022, m[:, 0] - 0.15), m[:, 1]), 0.007)
    down = smax(down, np.minimum(z - 1.44, 0.03 - m[:, 1]), 0.01)          # hidden under the collar in front
    return np.minimum(smax(down, m[:, 1] - 0.16, 0.01), cross)


CHEST_Y = front_y(lambda p: torso(mirror(p)) - 0.05, 0.0, 1.31)


def chest_unit(P):
    m = mirror(P)
    d = box(m, (0, CHEST_Y - 0.012, 1.315), (0.066, 0.03, 0.058), 0.014)
    d = smax(d, -box(m, (0, CHEST_Y - 0.045, 1.315), (0.045, 0.012, 0.037), 0.006), 0.005)
    bolts = ball(m, (0.056, CHEST_Y - 0.04, 1.362), 0.007)
    bolts = np.minimum(bolts, ball(m, (0.056, CHEST_Y - 0.04, 1.268), 0.007))
    rings = np.minimum(box(m, (0.132, front_y(lambda p: torso(mirror(p)) - 0.06, 0.132, 1.30), 1.30), (0.03, 0.012, 0.028), 0.008),
                       box(m, (0.132, front_y(lambda p: torso(mirror(p)) - 0.06, 0.132, 1.12), 1.12), (0.029, 0.012, 0.018), 0.006))
    buckle = box(m, (0, front_y(lambda p: waist(mirror(p)) - 0.026, 0.0, 1.045) - 0.004, 1.045), (0.046, 0.013, 0.036), 0.01)
    buckle = smax(buckle, -box(m, (0, front_y(lambda p: waist(mirror(p)) - 0.026, 0.0, 1.045) - 0.018, 1.045), (0.028, 0.01, 0.019), 0.005), 0.004)
    return np.minimum(np.minimum(np.minimum(d, bolts), rings), buckle)


def lights(P):
    m = mirror(P)
    d = box(m, (0, CHEST_Y - 0.036, 1.315), (0.044, 0.007, 0.036), 0.005)
    shin = box(m, (0.178, -0.166, 0.418), (0.04, 0.008, 0.022), 0.006, [V(1, 0, 0), V(0, 0.98, 0.2), V(0, -0.2, 0.98)])
    return np.minimum(d, shin)


def knees(P):
    m = mirror(P)
    pad = ell(m, KNEE + V(0, -0.078, 0.028), (0.082, 0.058, 0.092))
    pad = smax(pad, -ball(m, KNEE, 0.085), 0.01)
    pad = pad + 0.006 * np.exp(-((m[:, 2] - 0.548) / 0.008) ** 2)
    shin = box(m, (0.178, -0.135, 0.418), (0.062, 0.028, 0.058), 0.02, [V(1, 0, 0), V(0, 0.98, 0.2), V(0, -0.2, 0.98)])
    shin = smax(shin, -box(m, (0.178, -0.175, 0.418), (0.045, 0.014, 0.027), 0.006, [V(1, 0, 0), V(0, 0.98, 0.2), V(0, -0.2, 0.98)]), 0.006)
    return smin(pad, shin, 0.012)


def knee_straps(P):
    m = mirror(P)
    d = np.minimum(hoop(m, KNEE + V(0, 0.0, 0.035), (0.05, 0, 1), 0.118, 0.008, 0.018), hoop(m, (0.175, 0.0, 0.40), (0, 0, 1), 0.126, 0.008, 0.02))
    return d


def foot(m):
    f = smin(ell(m, (FOOT_X, -0.135, 0.105), (0.142, 0.205, 0.118)), ell(m, (FOOT_X - 0.004, 0.055, 0.115), (0.116, 0.125, 0.125)), 0.09)
    return smin(f, cap(m, (FOOT_X - 0.004, 0.02, 0.15), (FOOT_X - 0.012, 0.012, 0.32), 0.112, 0.122), 0.06)


def tread(m):
    q = m.copy()
    q[:, 2] = 0.10
    return foot(q)


def boots(P):
    m = mirror(P)
    d = smax(smax(foot(m), 0.05 - m[:, 2], 0.012), m[:, 2] - 0.335, 0.012)
    seam = 0.005 * np.exp(-((m[:, 1] + 0.055 + (m[:, 2] - 0.12) * 0.5) / 0.007) ** 2)
    return d + seam + 0.003 * noise(m, 22.0)


def boot_metal(P):
    m = mirror(P)
    f = foot(m)
    toe = smax(f - 0.016, m[:, 1] + 0.175 - 0.25 * np.maximum(m[:, 2] - 0.12, 0), 0.014)
    ridge = smax(f - 0.024, np.abs(m[:, 1] + 0.182 - 0.25 * np.maximum(m[:, 2] - 0.12, 0)) - 0.012, 0.01)
    heel = smax(f - 0.014, 0.10 - m[:, 1], 0.014)
    top = hoop(m, (FOOT_X - 0.012, 0.012, 0.335), (0, 0, 1), 0.124, 0.018, 0.026)
    side = smax(f - 0.016, np.maximum(np.abs(m[:, 1] - 0.03) - 0.042, np.abs(m[:, 2] - 0.20) - 0.03), 0.012)
    d = join_all([toe, ridge], 0.01)
    d = np.minimum(np.minimum(d, heel), np.minimum(top, side))
    return smax(d, 0.055 - m[:, 2], 0.01)


def boot_straps(P):
    m = mirror(P)
    f = foot(m)
    a = smax(f - 0.012, np.abs((m[:, 1] + 0.085) * 0.75 + (m[:, 2] - 0.19) * 0.66) - 0.022, 0.008)
    b = smax(f - 0.013, np.abs(m[:, 2] - 0.275) - 0.017, 0.008)
    return smax(np.minimum(a, b), 0.06 - m[:, 2], 0.008)


def buckles(P):
    m = mirror(P)
    d = box(m, (FOOT_X + 0.112, -0.055, 0.165), (0.012, 0.024, 0.024), 0.006)
    d = np.minimum(d, box(m, (FOOT_X + 0.112, 0.012, 0.275), (0.012, 0.02, 0.022), 0.006))
    return np.minimum(d, box(P, (0.273, -0.035, 0.972), (0.008, 0.018, 0.014), 0.005))


def soles(P):
    m = mirror(P)
    grip = 0.006 * step(0.4, 0.8, np.sin(m[:, 1] * 95)) * step(0.055, 0.03, m[:, 2])
    return smax(tread(m) - 0.022 + grip, np.abs(m[:, 2] - 0.034) - 0.034, 0.012)


def sole_glow(P):
    m = mirror(P)
    return smax(tread(m) - 0.027, np.abs(m[:, 2] - 0.047) - 0.0095, 0.006)


# ------------------------------------------------------------ the backpack
PC = V(0, 0.315, 1.335)
PH = V(0.185, 0.108, 0.172)


def pack_case(P):
    m = mirror(P)
    d = box(m, PC, PH, 0.034)
    lid = np.abs(m[:, 2] - (PC[2] + 0.078))
    d = d + 0.009 * np.exp(-(lid / 0.006) ** 2)
    panel = box(m, PC + V(0, PH[1] + 0.004, -0.055), (0.10, 0.012, 0.075), 0.01)
    d = smin(d, panel, 0.006)
    return d


def pack_metal(P):
    m = mirror(P)
    solid_ = box(m, PC, PH + 0.011, 0.034)
    e = np.stack([PH[0] + 0.011 - m[:, 0], PH[1] + 0.011 - np.abs(m[:, 1] - PC[1]), PH[2] + 0.011 - np.abs(m[:, 2] - PC[2])], axis=1)
    two = np.sort(e, axis=1)[:, 1]
    corner = smax(solid_, two - 0.036, 0.008)
    corner = smax(corner, -(np.abs(m[:, 2] - PC[2]) - 0.07), 0.008)
    lid = smax(solid_ + 0.003, np.abs(m[:, 2] - PC[2] - 0.078) - 0.014, 0.006)
    latch = box(m, PC + V(0.085, PH[1] + 0.012, 0.075), (0.022, 0.014, 0.034), 0.007)
    handle = chain(m, [PC + V(0.07, 0, PH[2]), PC + V(0.066, 0, PH[2] + 0.05), PC + V(-0.01, 0, PH[2] + 0.058)], [0.014, 0.013, 0.013], 0.01)
    return np.minimum(np.minimum(corner, lid), np.minimum(latch, handle))


def pack_dark(P):
    m = mirror(P)
    d = box(m, PC + V(PH[0] + 0.014, 0.0, -0.03), (0.02, 0.055, 0.075), 0.012)
    d = np.minimum(d, box(m, PC + V(0, PH[1] + 0.016, -0.055), (0.062, 0.01, 0.045), 0.008))
    d = np.minimum(d, box(m, PC + V(0, -PH[1] - 0.012, 0), (0.12, 0.03, 0.13), 0.02))
    d = np.minimum(d, cap(m, PC + V(0.12, 0.01, -PH[2] - 0.02), PC + V(-0.12, 0.01, -PH[2] - 0.02), 0.026))
    return d


def pack_glow(P):
    m = mirror(P)
    d = box(m, PC + V(PH[0] + 0.033, 0.0, -0.03), (0.006, 0.018, 0.05), 0.005)
    d = np.minimum(d, box(m, PC + V(0, PH[1] + 0.027, -0.055), (0.036, 0.006, 0.022), 0.005))
    return np.minimum(d, box(m, PC + V(0.14, PH[1] + 0.002, -0.055), (0.011, 0.007, 0.06), 0.005))


def bracer(P):
    """The wrist computer, on the left forearm only."""
    q = P.copy()
    q[:, 0] = -q[:, 0]
    a = (q - E) @ U
    r = np.linalg.norm(q - E - a[:, None] * U, axis=1)
    d = smax(np.abs(r - 0.071) - 0.009, np.abs(a - 0.105) - 0.05, 0.007)
    return smin(d, box(q, E + U * 0.105 + FWD * 0.078, (0.036, 0.046, 0.016), 0.01, [PN, U, FWD]), 0.01)


def bracer_glow(P):
    q = P.copy()
    q[:, 0] = -q[:, 0]
    return box(q, E + U * 0.105 + FWD * 0.094, (0.026, 0.035, 0.005), 0.004, [PN, U, FWD])


ARMS = (V(-0.95, -0.30, 0.80), V(0.95, 0.20, 1.72))
TRUNK = (V(-0.36, -0.36, 0.98), V(0.36, 0.26, 1.72))
LEGS = (V(-0.42, -0.42, -0.02), V(0.42, 0.28, 1.12))
PACK = (V(-0.30, 0.12, 1.08), V(0.30, 0.48, 1.62))
PIECES = [
    ("shirt", shirt, TRUNK, 0.010, 1400, "shirt"), ("jacket", jacket, (V(-0.56, -0.30, 1.08), V(0.56, 0.30, 1.72)), 0.0075, 9000, "jacket"),
    ("hem", hem, TRUNK, 0.0065, 1800, "jacket2"), ("pockets", pockets, TRUNK, 0.006, 500, "jacket2"), ("collar", collar, TRUNK, 0.0065, 6500, "trim"),
    ("cuffs", cuffs, (V(-0.62, -0.18, 1.15), V(0.62, 0.18, 1.52)), 0.0065, 3000, "trim"), ("bare", bare, ARMS, 0.0065, 5200, "skin"),
    ("gloves", gloves, ARMS, 0.0065, 6400, "glove"), ("glove_trim", glove_trim, ARMS, 0.005, 1700, "leather"), ("pants", pants, LEGS, 0.009, 5200, "pants"),
    ("belt", belt, LEGS, 0.007, 3000, "leather"), ("harness", harness, TRUNK, 0.0055, 1600, "leather"), ("chest", chest_unit, (V(-0.2, -0.32, 0.98), V(0.2, -0.05, 1.42)), 0.0045, 1800, "steel"),
    ("lights", lights, (V(-0.26, -0.33, 0.36), V(0.26, -0.05, 1.40)), 0.0045, 260, "cyan"), ("knees", knees, (V(-0.3, -0.24, 0.32), V(0.3, 0.05, 0.68)), 0.0055, 2600, "guard"),
    ("knee_straps", knee_straps, (V(-0.34, -0.18, 0.34), V(0.34, 0.16, 0.62)), 0.006, 1300, "leather"), ("boots", boots, LEGS, 0.0075, 3600, "leather"),
    ("boot_metal", boot_metal, LEGS, 0.0065, 6000, "steel"), ("boot_straps", boot_straps, LEGS, 0.0055, 1500, "dark"), ("buckles", buckles, LEGS, 0.0045, 500, "brass"),
    ("soles", soles, LEGS, 0.0065, 2600, "dark"), ("sole_glow", sole_glow, LEGS, 0.0055, 1300, "cyan"),
    ("pack_case", pack_case, PACK, 0.006, 2200, "case"), ("pack_metal", pack_metal, PACK, 0.0055, 3600, "steel"), ("pack_dark", pack_dark, PACK, 0.006, 1300, "dark"),
    ("pack_glow", pack_glow, PACK, 0.0045, 400, "cyan"), ("bracer", bracer, ARMS, 0.0055, 1200, "steel"), ("bracer_glow", bracer_glow, ARMS, 0.004, 120, "cyan"),
]


def build():
    out = {}
    for name, f, (lo, hi), cell, tris, mat in PIECES:
        out[name] = solid(name, f, lo, hi, cell, tris, mat)
    return out
