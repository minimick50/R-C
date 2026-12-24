"""Sings: writes the star whales' songs to assets/sfx/whale_song_1..3.ogg. Needs numpy, scipy and soundfile.  Run: python whale_song.py <out_dir>

Each song is a few long notes that slide up or down, with a voice made of a dozen overtones, heard from the far end of a very big room."""
import sys
import numpy as np
import soundfile as sf
from scipy.signal import fftconvolve

RATE = 32000
SONGS = [[(0.0, 2.3, 150, 236, 0.9), (1.9, 2.4, 236, 128, 1.0), (4.3, 1.2, 310, 420, 0.4)],
         [(0.0, 1.5, 98, 104, 0.8), (1.2, 2.8, 112, 210, 1.0), (3.6, 1.6, 420, 300, 0.45)],
         [(0.0, 3.2, 262, 118, 1.0), (2.9, 1.0, 190, 340, 0.6), (3.8, 2.0, 330, 176, 0.7)]]


def note(rng, seconds, low, high):
    n = int(seconds * RATE)
    t = np.arange(n) / RATE
    k = t / seconds
    slide = low * (high / low) ** (k * k * (3 - 2 * k))
    slide = slide * (1 + 0.012 * np.sin(2 * np.pi * 4.7 * t + rng.uniform(0, 6)) * np.clip(k * 3, 0, 1))
    turn = 2 * np.pi * np.cumsum(slide) / RATE
    out = np.zeros(n)
    for h in range(1, 13):
        # The mouth opens and shuts: overtones near its size come through best
        mouth = 420 + 520 * np.sin(np.pi * k) ** 2
        out += np.sin(turn * h + rng.uniform(0, 6)) / h ** 0.7 * np.exp(-((slide * h - mouth) / 460) ** 2)
    breath = np.convolve(rng.normal(0, 1, n), np.ones(24) / 24, "same") * 0.10
    return (out + breath) * np.sin(np.pi * np.clip(k, 0, 1)) ** 0.7


def room(rng, seconds=4.2):
    n = int(seconds * RATE)
    t = np.arange(n) / RATE
    tail = rng.normal(0, 1, n) * np.exp(-t * 1.5) * np.clip(t * 14, 0, 1)
    return np.convolve(tail, np.ones(9) / 9, "same")


for i, song in enumerate(SONGS):
    rng = np.random.default_rng(i + 5)
    dry = np.zeros(int(6.2 * RATE))
    for at, length, low, high, loud in song:
        v = note(rng, length, low, high) * loud
        a = int(at * RATE)
        dry[a:a + len(v)] += v[:len(dry) - a]
    wet = fftconvolve(dry, room(rng))[:int(9.0 * RATE)]
    out = np.zeros(len(wet))
    out[:len(dry)] = dry / np.abs(dry).max() * 0.42
    out += wet / np.abs(wet).max() * 0.62
    out *= np.clip((len(out) - np.arange(len(out))) / (1.6 * RATE), 0, 1)
    out = out / np.abs(out).max() * 0.7
    # In pieces: the encoder falls over on long blocks
    with sf.SoundFile(f"{sys.argv[1]}/whale_song_{i + 1}.ogg", "w", RATE, 1, format="OGG", subtype="VORBIS") as f:
        for k in range(0, len(out), 8192):
            f.write(out[k:k + 8192].astype(np.float32))
