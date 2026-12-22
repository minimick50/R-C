"""Evens out the takes of every sound effect: measures how loud each one is and writes the difference into
assets/sfx/index.json as "trim", so that a sound is as loud the tenth time as the first.  The recordings are not touched.

Run after adding or changing effects:  python3 tools/audio/level_sfx.py      (needs numpy and ffmpeg)
"""
import json
import os
import subprocess

import numpy as np

DIR = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "sfx")
MOST = 9.0      # never move a take by more than this many dB


def loudness(path):
    """The loudest tenth of a second, weighted roughly as ears hear it, in dB."""
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", path, "-ac", "1", "-ar", "48000", "-af", "highpass=f=38,treble=g=4:f=1500", "-f", "f32le", "-"], capture_output=True, check=True).stdout
    x = np.frombuffer(raw, np.float32)
    w = 4800
    if len(x) < w:
        x = np.pad(x, (0, w - len(x)))
    return 10 * np.log10(np.convolve(x ** 2, np.ones(w) / w, "valid")[::480].max() + 1e-9)


def main():
    p = os.path.join(DIR, "index.json")
    index = json.load(open(p))
    moved = 0
    for name, v in index.items():
        n = int(v["n"])
        v.pop("trim", None)
        if n < 2:
            continue
        level = [loudness(os.path.join(DIR, "%s_%d.ogg" % (name, i + 1))) for i in range(n)]
        want = float(np.median(level))
        trim = [round(float(np.clip(want - a, -MOST, MOST)), 1) for a in level]
        if max(map(abs, trim)) >= 0.5:
            v["trim"] = trim
            moved += 1
    json.dump(index, open(p, "w"), separators=(",", ":"), sort_keys=True)
    print("evened out %d of %d effects" % (moved, len(index)))


if __name__ == "__main__":
    main()
