"""Renders side-on icons of the weapon models for the interface. Run: python icons.py <models_dir> <out_dir>"""
import sys, os, math, json
import bpy
from mathutils import Vector
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
src, out = sys.argv[1:3]
os.makedirs(out, exist_ok=True)
for n in ["blaster", "crossbow", "phaser", "scattergun", "arc", "seeker", "frost", "prism", "grav", "disc", "hammer"]:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=f"{src}/gun_{n}.glb")
    sc = bpy.context.scene
    raw = open(f"{src}/gun_{n}.glb", "rb").read()
    info = json.loads(raw[20:20 + int.from_bytes(raw[12:16], "little")])
    paint = {m["name"]: m.get("pbrMetallicRoughness", {}).get("baseColorFactor", [1, 1, 1, 1]) for m in info["materials"]}
    for m in bpy.data.materials:      # the vertex colours are masks for the game's shader, not paint
        bsdf = next((q for q in m.node_tree.nodes if q.type == "BSDF_PRINCIPLED"), None) if m.node_tree else None
        for link in list(bsdf.inputs["Base Color"].links) if bsdf else []:
            m.node_tree.links.remove(link)
        if bsdf:
            bsdf.inputs["Base Color"].default_value = paint.get(m.name, [1, 1, 1, 1])
    pts = [o.matrix_world @ v.co for o in sc.objects if o.type == "MESH" for v in o.data.vertices]
    lo = Vector([min(p[i] for p in pts) for i in range(3)])
    hi = Vector([max(p[i] for p in pts) for i in range(3)])
    c = (lo + hi) / 2
    cam = bpy.data.cameras.new("c")
    cam.type = "ORTHO"
    cam.ortho_scale = max(hi.y - lo.y, (hi.z - lo.z) * 1.9) * 1.12
    co = bpy.data.objects.new("c", cam)
    d = Vector((-1, -0.22, 0.25)).normalized() if n != "hammer" else Vector((0.1, -1, 0.15)).normalized()
    co.location = c + d * 5
    co.rotation_euler = (-d).to_track_quat("-Z", "Y").to_euler()
    if n == "hammer":
        cam.ortho_scale = (hi.z - lo.z) * 1.0
        co.rotation_euler.rotate_axis("Z", math.radians(60))
        cam.ortho_scale *= 1.05
    sc.collection.objects.link(co)
    sc.camera = co
    for rot, e in (((0.9, 0.2, 0.6), 4.0), ((1.2, 0, 2.4), 2.0), ((2.4, 0.3, 1.2), 1.2)):
        l = bpy.data.lights.new("l", "SUN")
        l.energy = e
        o = bpy.data.objects.new("l", l)
        o.rotation_euler = rot
        sc.collection.objects.link(o)
    w = bpy.data.worlds.new("w")
    sc.world = w
    w.use_nodes = True
    w.node_tree.nodes["Background"].inputs[0].default_value = (0.7, 0.8, 1, 1)
    w.node_tree.nodes["Background"].inputs[1].default_value = 0.8
    sc.render.engine = "CYCLES"
    sc.cycles.samples = 24
    sc.cycles.use_denoising = False
    sc.view_settings.view_transform = "Standard"
    sc.render.film_transparent = True
    sc.render.resolution_x, sc.render.resolution_y = 192, 100
    sc.render.filepath = f"{out}/gun_{n}.png"
    bpy.ops.render.render(write_still=True)
