"""Heaped clouds for the worlds above a cloud sea (assets/models/sky/heap_*.glb), about 2 wide and 1 high, flat below.

Run:  python clouds.py <out_dir> [preview_dir] [name ...]      (needs bpy, numpy and scikit-image)
"""
import math
import os
import sys

import bpy  # noqa: F401
import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from common import *  # noqa: E402,F403
from forge import piece, span  # noqa: E402
from sculpt import V, noise, smin  # noqa: E402

OUT, PREV, ONLY = sys.argv[1], (sys.argv[2] if len(sys.argv) > 2 else ""), sys.argv[3:]
reset()
paint(cloud_white=((0.93, 0.93, 0.95), 1.0, 0))

# [seed, how long, how high, how many towers]
for name, seed, long, high, towers in (("heap_a", 3, 1.0, 0.95, 3), ("heap_b", 11, 1.25, 0.62, 4), ("heap_c", 23, 0.8, 1.25, 2)):
    if ONLY and name not in ONLY:
        continue
    rng = np.random.default_rng(seed)
    span((-1.9, -0.4, -1.4), (1.9, 1.9, 1.4))
    balls = []
    for t in range(towers):
        x, z = (t - (towers - 1) / 2) * 1.1 * long / max(towers - 1, 1) * 1.05 + rng.uniform(-0.1, 0.1), rng.uniform(-0.14, 0.14)
        top = high * (1.0 - 0.42 * abs(x) / long) * rng.uniform(0.75, 1.0)
        r = rng.uniform(0.4, 0.5)
        y = 0.0
        while y < top - r * 0.6:
            balls.append((x + rng.uniform(-0.06, 0.06), y, z + rng.uniform(-0.06, 0.06), r))
            y += r * 0.62
            r *= 0.82
    for k in range(14):
        a = rng.uniform(0, math.tau)
        balls.append((math.cos(a) * long * rng.uniform(0.6, 0.95), rng.uniform(-0.08, 0.08), math.sin(a) * 0.55 * rng.uniform(0.6, 1.0), rng.uniform(0.2, 0.34)))
    core = np.array(balls)
    # Smaller heads all over the big ones, and smaller still on those
    for n, lo, hi in ((90, 0.10, 0.17), (300, 0.045, 0.08)):
        more = []
        base = np.array(balls)
        while len(more) < n:
            b = base[rng.integers(len(base))]
            d = rng.normal(size=3)
            d /= np.linalg.norm(d)
            if d[1] < -0.15:
                continue
            p = b[:3] + d * b[3] * 0.93
            if min(np.linalg.norm(core[:, :3] - p, axis=1) - core[:, 3]) < -0.09 or p[1] < -0.05:
                continue
            more.append((*p, rng.uniform(lo, hi)))
        balls += more
    B = np.array(balls)

    def field(Q):
        d = np.full(len(Q), 9.0)
        for x, y, z, r in B:
            k = 0.10 if r > 0.18 else (0.05 if r > 0.09 else 0.028)
            d = smin(d, np.linalg.norm(Q - V(x, y, z), axis=1) - r, k)
        floor = -0.1 - Q[:, 1] + 0.05 * noise(Q, 2.0)
        return np.maximum(d, floor)

    t = Thing(name)
    t.part("body", (0, 0, 0), [piece("cloud_white", field, 9000, 0.024, 0.09)])
    t.save(OUT, PREV, samples=20, distance=0.5, view=((0, 0.45, 0), 5.2, -28))
