extends RefCounted
## Colours and faces for the sculpted cast (models from tools/blender/make_people.py).
## Slots: 0 skin, 1 hair, 2 coat, 3 trim, 4 shirt, 5 trousers, 6 boots, 7 leather,
## 8 brass, 9 accent, 10 dark, 11 steel, 12 top hair, 13 extra, 14 extra 2, 15 white.

const Rig = preload("res://scripts/rig.gd")

const LOOKS := {
	"hero": {
		"colors": [Color(0.93, 0.70, 0.54), Color(0.34, 0.18, 0.10), Color(0.09, 0.34, 0.41), Color(0.82, 0.58, 0.27),
			Color(0.95, 0.90, 0.79), Color(0.33, 0.27, 0.24), Color(0.32, 0.19, 0.12), Color(0.50, 0.31, 0.17),
			Color(0.95, 0.74, 0.34), Color(0.80, 0.19, 0.16), Color(0.13, 0.10, 0.11), Color(0.78, 0.81, 0.85), Color(0.34, 0.18, 0.10)],
		"face": {"iris_color": Color(0.15, 0.43, 0.49), "brow_color": Color(0.24, 0.12, 0.07), "face_seed": 0.13},
	},
}


static func make(parent: Node3D, who: String) -> Node3D:
	var look: Dictionary = LOOKS[who]
	return Rig.make(parent, look.get("model", who), look["colors"], look.get("face", {}))
