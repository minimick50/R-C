"""The billows of a cloud sea seen from above, tiling (assets/textures/billows.png): red is height, green and blue the slope
towards x and z (0.5 is level), alpha how open to the sky it is.  Run: python billows.py <out.png>
"""
import sys

import numpy as np
from PIL import Image

N = 512
rng = np.random.default_rng(41)
ax = (np.arange(N) + 0.5) / N
U, W = np.meshgrid(ax, ax, indexing="xy")


def smax(a, b, k):
    h = np.maximum(k - np.abs(a - b), 0) / k
    return np.maximum(a, b) + h * h * k * 0.25


def heads(n, lo, hi, k):
    """Round heads of many sizes, leaning into one another."""
    out = np.zeros((N, N))
    for _ in range(n):
        x, z, r, up = rng.random(), rng.random(), rng.uniform(lo, hi), rng.uniform(0.6, 1.0)
        dx = np.abs(U - x)
        dz = np.abs(W - z)
        d = np.hypot(np.minimum(dx, 1 - dx), np.minimum(dz, 1 - dz)) / r
        out = smax(out, np.sqrt(np.clip(1 - d * d, 0, 1)) * up, k)
    return out / out.max()


def blur(a, s):
    f = np.fft.fftfreq(N) * N
    g = np.exp(-2 * (np.pi * s) ** 2 * (f[:, None] ** 2 + f[None, :] ** 2))
    return np.fft.ifft2(np.fft.fft2(a) * g).real


big, mid, small = heads(34, 0.09, 0.21, 0.12), heads(260, 0.028, 0.066, 0.1), heads(2200, 0.010, 0.024, 0.08)
h = big + mid * (0.16 + 0.26 * big) + small * (0.05 + 0.08 * big)
h = (h - h.min()) / (h.max() - h.min())
sx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * N / 2
sz = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * N / 2
open_ = np.clip(0.62 + 1.6 * (h - blur(h, 0.022)) + 0.7 * (h - blur(h, 0.08)), 0, 1)
SLOPE = 26.0         # the shader multiplies by the same
out = np.stack([h, np.clip(sx / SLOPE * 0.5 + 0.5, 0, 1), np.clip(sz / SLOPE * 0.5 + 0.5, 0, 1), open_], axis=-1)
print("slopes up to", np.abs(sx).max().round(1), np.percentile(np.abs(sx), 99).round(1))
Image.fromarray((out * 255 + 0.5).astype(np.uint8), "RGBA").save(sys.argv[1], optimize=True)
