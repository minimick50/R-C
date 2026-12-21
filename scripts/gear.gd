extends RefCounted
## Colours for the sculpted weapons, shields and hats (tools/blender/make_gear.py).
## Slots: 0 wood, 1 dark wood, 2 glow, 3 cloth, 4 cloth 2, 5 glass, 7 leather,
## 8 brass, 9 accent, 10 dark, 11 steel, 15 white.

const Toon = preload("res://scripts/toon.gd")

const BASE := {
	0: Color(0.52, 0.29, 0.15), 1: Color(0.32, 0.18, 0.11), 2: Color(0.45, 0.90, 1.0), 3: Color(0.10, 0.36, 0.43),
	4: Color(0.93, 0.88, 0.76), 5: Color(0.62, 0.90, 0.95), 6: Color(0.3, 0.18, 0.12), 7: Color(0.36, 0.21, 0.13),
	8: Color(0.95, 0.73, 0.33), 9: Color(0.80, 0.19, 0.16), 10: Color(0.12, 0.10, 0.12), 11: Color(0.74, 0.77, 0.82),
	12: Color(0.5, 0.5, 0.5), 13: Color(0.5, 0.5, 0.5), 14: Color(0.5, 0.5, 0.5), 15: Color(0.95, 0.95, 0.93),
}
const LOOKS := {
	"hat_straw": {3: Color(0.93, 0.77, 0.42)},
	"hat_sailor": {3: Color(0.12, 0.27, 0.52), 15: Color(0.97, 0.96, 0.93)},
	"hat_tricorn": {3: Color(0.17, 0.15, 0.20), 9: Color(0.72, 0.18, 0.17)},
	"hat_ember": {2: Color(1.0, 0.52, 0.14), 9: Color(1.0, 0.36, 0.12)},
	"hat_gale": {8: Color(1.0, 0.80, 0.34)},
	"musket": {0: Color(0.40, 0.25, 0.16), 3: Color(0.62, 0.52, 0.36), 8: Color(0.70, 0.56, 0.30)},
	"crossbow": {3: Color(0.86, 0.76, 0.54)},
}
const GLOWS := {"gale_blaster": 0.9, "hat_ember": 1.0, "hat_gale": 0.6}


static func make(parent: Node3D, item: String, over := {}) -> MeshInstance3D:
	var cols: Array = []
	for i in 16:
		cols.append(over.get(i, LOOKS.get(item, {}).get(i, BASE[i])))
	var mi := Toon.sculpt(parent, item, cols)
	if GLOWS.has(item):
		(mi.material_override as ShaderMaterial).set_shader_parameter("pal_glow", Vector2(2, GLOWS[item]))
	return mi
