"""Stops Godot storing a shadow shape for models that never use it: about a tenth of the whole download.

The engine only draws shadows from that second copy when a material is solid, hides its back faces, and neither cuts holes nor moves
points. shaders/surf.gdshader, which nearly everything wears, cuts holes to dissolve things, so for those models the copy is never
read. The cliffs wear a plain shader and do use theirs. Run after adding models, then import: python3 tools/dev/noshade.py
"""
import glob, os

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", "assets", "models"))
WANTED = "cliffs"
n = 0
for p in glob.glob(os.path.join(ROOT, "**", "*.glb.import"), recursive=True):
    keep = os.path.basename(os.path.dirname(p)) == WANTED
    s = open(p).read()
    t = s.replace("meshes/create_shadow_meshes=%s" % str(not keep).lower(), "meshes/create_shadow_meshes=%s" % str(keep).lower())
    if t != s:
        open(p, "w").write(t)
        n += 1
print("%d models changed" % n)
