"""Stops Godot storing a shadow shape for models that never use it, about 1% off every one of them.

The game draws the shadow of a rigid model of three or more colours with a shape of its own (Models._give_shade), so the one
Godot makes on import is only dead weight in the download. Run after adding models, then import: python3 tools/dev/noshade.py
"""
import json, os, struct

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", "assets", "models"))
n = 0
for a, _, files in os.walk(ROOT):
    for f in files:
        p = os.path.join(a, f)
        if not f.endswith(".glb") or not os.path.exists(p + ".import"):
            continue
        d = open(p, "rb").read()
        size = struct.unpack("<I", d[12:16])[0]
        j = json.loads(d[20:20 + size])
        if j.get("skins") or not all(len(m["primitives"]) >= 3 for m in j["meshes"]):
            continue
        s = open(p + ".import").read()
        t = s.replace("meshes/create_shadow_meshes=true", "meshes/create_shadow_meshes=false")
        if t != s:
            open(p + ".import", "w").write(t)
            n += 1
print("%d models changed" % n)
