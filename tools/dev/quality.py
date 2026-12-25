"""Nothing in the game may lose detail. Compares every model, picture and sound with quality.json, the state that was agreed to be good enough.

quality.py           says what has less detail than it had, or has gone while something still uses it; ends with 1 if there is anything
quality.py --root X  the same for a copy of the project, such as the one that is being packed
quality.py --raise   takes over whatever has more detail now, and anything new. It never lowers a figure.

A figure is only ever lowered by hand in quality.json, one at a time, with before and after pictures from close by that nobody could tell apart.
"""
import json
import os
import re
import struct
import sys

import soundfile
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = sys.argv[sys.argv.index("--root") + 1] if "--root" in sys.argv else os.path.dirname(os.path.dirname(HERE))
BOOK = os.path.join(HERE, "quality.json")
PLAIN = {"project.godot": [r"^lights_and_shadows/directional_shadow/size=(\d+)", r"^anti_aliasing/quality/msaa_3d=(\d+)"], "autoload/game.gd": [r"^var quality[^=]*= ?(\d+)"]}
# Anybody with a face is checked piece by piece: a head, a hand and a jacket each keep every triangle they have
PEOPLE = re.compile(r"(jax|pip|folk_|enemy_|boss_|colossus|krell/|makers/|fair/dandy|outlands/(woolly|great_moth|sky_whale))")
# Ways of making the engine drop detail sooner. None of them is used, and none may be
CHEATS = ("mesh_lod_threshold", "lod_change/threshold_pixels", "lod_bias")


def model(path):
    d = open(path, "rb").read()
    j = json.loads(d[20:20 + struct.unpack("<I", d[12:16])[0]])
    out = {}
    for m in j.get("meshes", []):
        for p in m["primitives"]:
            a = j["accessors"]
            n = a[p["indices"]]["count"] if "indices" in p else a[p["attributes"]["POSITION"]]["count"]
            out[m.get("name", "?")] = out.get(m.get("name", "?"), 0) + n // 3
    each = {"triangles of " + k: v for k, v in out.items()} if PEOPLE.search(os.path.relpath(path, os.path.join(ROOT, "assets/models"))) else {}
    return {**each, "triangles": sum(out.values()), "parts": len(out), "materials": len(j.get("materials", [])), "bones": sum(len(s["joints"]) for s in j.get("skins", [])), "moves": len(j.get("animations", []))}


def look(path):
    kind = path.rsplit(".", 1)[-1].lower()
    if kind == "glb":
        return model(path)
    if kind in ("png", "jpg", "jpeg", "webp"):
        with Image.open(path) as im:
            return {"wide": im.width, "high": im.height}
    if kind in ("ogg", "wav", "mp3"):
        i = soundfile.info(path)
        return {"rate": i.samplerate, "channels": i.channels, "seconds": round(i.duration, 1), "bits_a_second": int(os.path.getsize(path) * 8 / max(i.duration, 0.1))}
    return None


def now():
    out = {}
    for base, _, files in os.walk(os.path.join(ROOT, "assets")):
        for f in sorted(files):
            p = os.path.join(base, f)
            v = look(p)
            if v:
                out[os.path.relpath(p, ROOT)] = v
    for f, rules in PLAIN.items():
        text = open(os.path.join(ROOT, f)).read()
        for k, r in enumerate(rules):
            m = re.search(r, text, re.M)
            out["%s#%d" % (f, k)] = {"value": int(m.group(1)) if m else 0}
    return out


def used(name, words):
    stem = os.path.splitext(os.path.basename(name))[0]
    return stem in words


have = now()
if not os.path.exists(BOOK) or "--raise" in sys.argv:
    book = json.load(open(BOOK)) if os.path.exists(BOOK) else {}
    for f, v in have.items():
        old = book.get(f, {})
        book[f] = {k: max(v[k], old.get(k, v[k])) for k in v}
    json.dump(book, open(BOOK, "w"), indent=0, sort_keys=True)
    print("quality: %d things written down" % len(book))
book = json.load(open(BOOK))
bad = []
words = ""
for base, _, files in os.walk(ROOT):
    if any(k in base for k in ("/.git", "/.godot", "/build", "/dist", "/tools", "/docs")):
        continue
    for f in files:
        if f.endswith((".gd", ".tscn", ".tres", ".godot", ".gdshader", ".json")):
            words += open(os.path.join(base, f), errors="ignore").read()
for f, was in book.items():
    if f not in have:
        if used(f, words):
            bad.append("%s has gone, and something still uses it" % f)
        continue
    for k, n in was.items():
        # The same sound can be packed a little tighter without anybody hearing it; a model or a picture may lose nothing at all
        if have[f].get(k, 0) < n * (0.97 if k in ("bits_a_second", "seconds") else 1.0):
            bad.append("%s: %s was %s, now %s" % (f, k.replace("_", " "), n, have[f].get(k, 0)))
for c in CHEATS:
    if c in words:
        bad.append("something sets %s, which drops detail sooner" % c)
for b in bad:
    print("LESS DETAIL:", b)
print("quality: %d things checked, %d worse than they were" % (len(book), len(bad)))
sys.exit(1 if bad else 0)
