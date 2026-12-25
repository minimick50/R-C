"""Finds out where each take of a sound that has to be heard at once really begins, and writes it into assets/sfx/index.json as "from", in seconds.
Some recordings swell up for half a second before the blow comes: right for a door, wrong for a hammer. The recordings are not touched; Sfx starts
them there.

Run after adding or changing effects, after level_sfx.py:  python3 tools/audio/start_sfx.py      (needs numpy and ffmpeg)
"""
import json
import os
import subprocess

import numpy as np

DIR = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "sfx")
RATE = 48000
LATE = 0.030        # as long as this is nothing anybody notices
# Blows, shots, blasts, steps, things picked up and buttons. Doors, horns, voices, engines, gusts and whatever gathers its strength may take their time.
AT_ONCE = ("exp_ foot_ imp_ jax_ land_ pick_ slam_ swing_ ui_ wx_ crystal_ power_up sparkle tell_target en_shield_break en_die_robot en_trooper_shot wpn_arc wpn_blaster "
           "wpn_crossbow wpn_disc wpn_dry wpn_frost wpn_hammer wpn_plasma wpn_prism wpn_scatter wpn_seeker wpn_switch wpn_phaser_start ship_guns").split()


def begins(path):
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", path, "-ac", "1", "-ar", str(RATE), "-f", "f32le", "-"], capture_output=True).stdout
    x = np.frombuffer(raw, np.float32)
    w = RATE // 250
    loud = np.sqrt(np.convolve(x ** 2, np.ones(w) / w, "same"))
    t = int(np.nonzero(loud > loud.max() * 0.25)[0][0])
    if t / RATE <= LATE:
        return 0.0
    # The quietest instant just before it, so that it does not begin with a click
    a, b = max(0, t - int(0.022 * RATE)), t - int(0.005 * RATE)
    at = (a + int(np.argmin(loud[a:b]))) / RATE
    return round(at, 3) if at > 0.025 else 0.0


def main():
    p = os.path.join(DIR, "index.json")
    index = json.load(open(p))
    moved = []
    for name, v in index.items():
        v.pop("from", None)
        if v.get("loop") or not name.startswith(tuple(AT_ONCE)):
            continue
        start = [begins(os.path.join(DIR, "%s_%d.ogg" % (name, i + 1))) for i in range(int(v["n"]))]
        if max(start) > 0.0:
            v["from"] = start
            moved += ["%s_%d %d ms" % (name, i + 1, s * 1000) for i, s in enumerate(start) if s > 0.0]
    json.dump(index, open(p, "w"), separators=(",", ":"), sort_keys=True)
    print(len(moved), "takes begin later in their file:", ", ".join(moved))


if __name__ == "__main__":
    main()
