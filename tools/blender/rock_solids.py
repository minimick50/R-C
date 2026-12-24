"""Makes assets/models/rock_solids.glb: a plain, few-sided copy of every rock that is scattered about, for people to bump into (see
scripts/world/rock_solids.gd). Run:  python rock_solids.py <project>      (needs bpy)"""
import os
import sys

import bpy

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from common import export, reset  # noqa: E402

ROOT = sys.argv[1]
SIDES = {"wall_a": 260, "wall_b": 260, "wall_c": 260, "crag": 120, "slabs": 90, "pillar": 130, "rock": 70, "rock_bare": 70, "basalt": 90}
reset()
out = []
for name, sides in SIDES.items():
    path = next(p for p in (os.path.join(ROOT, "assets/models", d, name + ".glb") for d in ("cliffs", "plants")) if os.path.exists(p))
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=path)
    new = [o for o in bpy.data.objects if o not in before and o.type == "MESH"]
    bpy.ops.object.select_all(action="DESELECT")
    for o in new:
        o.select_set(True)
    bpy.context.view_layer.objects.active = new[0]
    if len(new) > 1:
        bpy.ops.object.join()
    ob = bpy.context.view_layer.objects.active
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    m = ob.modifiers.new("weld", "WELD")
    m.merge_threshold = 0.01
    m = ob.modifiers.new("thin", "DECIMATE")
    m.ratio = min(1.0, sides / max(1, sum(len(p.vertices) - 2 for p in ob.data.polygons)))
    for mod in list(ob.modifiers):
        bpy.ops.object.modifier_apply(modifier=mod.name)
    while ob.data.uv_layers:
        ob.data.uv_layers.remove(ob.data.uv_layers[0])
    while ob.data.color_attributes:
        ob.data.color_attributes.remove(ob.data.color_attributes[0])
    ob.data.materials.clear()
    ob.name = ob.data.name = name
    out.append(ob)
    print(name, sum(len(p.vertices) - 2 for p in ob.data.polygons), "sides")
export(os.path.join(ROOT, "assets/models/rock_solids.glb"), out)
