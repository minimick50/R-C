"""The crackle of a fire (assets/sfx/amb_fire_1.ogg): a low roar that breathes, a soft hiss, and snaps of burning wood at random moments, a few of them
loud. Everything is laid round a circle, so the loop has no seam. usage: python fire.py   (needs numpy and ffmpeg)"""
import os
import subprocess

import numpy as np

RATE, LONG = 44100, 11.0
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "sfx", "amb_fire_1.ogg")
rng = np.random.default_rng(77)
n = int(RATE * LONG)
freq = np.fft.rfftfreq(n, 1 / RATE)


def coloured(lo, hi, slope):
    """noise between two pitches, falling off by slope; made in the spectrum, so its end runs into its beginning"""
    s = rng.normal(size=len(freq)) + 1j * rng.normal(size=len(freq))
    f = np.maximum(freq, 1.0)
    s *= f ** slope * (1 / (1 + (lo / f) ** 4)) * (1 / (1 + (f / hi) ** 4))
    x = np.fft.irfft(s, n)
    return x / np.sqrt(np.mean(x ** 2))


t = np.arange(n) / RATE
breath = 0.75 + 0.25 * sum(np.sin(2 * np.pi * k / LONG * t + p) * a for k, p, a in ((3, 0.4, 0.5), (7, 1.9, 0.3), (17, 4.0, 0.3), (31, 2.2, 0.2)))
x = 0.055 * coloured(55, 260, -0.8) * breath + 0.010 * coloured(1500, 6500, -0.3) * breath ** 2
at = 0.0
while at < LONG:
    at += rng.exponential(1 / 11.0)
    loud = min(0.5, 0.035 * rng.pareto(1.7) + 0.02)
    long = rng.uniform(0.002, 0.011) * (1 + loud)
    m = int(RATE * long * 8)
    snap = rng.normal(size=m) * np.exp(-np.arange(m) / (RATE * long))
    pitch = rng.uniform(900, 4200)
    snap = snap * 0.45 + np.sin(2 * np.pi * pitch * np.arange(m) / RATE) * np.exp(-np.arange(m) / (RATE * long * 0.6)) * 0.55
    snap[: 22] *= np.linspace(0, 1, 22)
    # A big one breaks in several
    for k in range(1 + (loud > 0.16) * rng.integers(1, 4)):
        i = (int(at * RATE) + int(k * rng.uniform(0.012, 0.05) * RATE) + np.arange(m)) % n
        x[i] += snap * loud * 0.7 ** k
x *= 0.8 / np.abs(x).max()
wav = "/tmp/fire_crackle.raw"
(x * 32767).astype("<i2").tofile(wav)
subprocess.run(["ffmpeg", "-y", "-v", "error", "-f", "s16le", "-ar", str(RATE), "-ac", "1", "-i", wav, "-c:a", "libvorbis", "-q:a", "3", OUT], check=True)
os.remove(wav)
print("fire: %.1f s, loudness %.1f dB, seam %.4f, %d KB" % (LONG, 10 * np.log10(np.mean(x ** 2)), abs(x[0] - x[-1]), os.path.getsize(OUT) // 1024))
