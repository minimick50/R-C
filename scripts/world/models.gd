class_name Models
extends RefCounted
## Loads the Blender models in assets/models and dresses them in the game's materials.
## A material's name in Blender decides its surface: "<kind>_<anything>", such as paint_body, leather_strap or glow_eye.
## The kinds are the ones in Surf.KINDS, plus glow, glass, holo and lens. The Blender colour, roughness and metalness are the
## defaults; a palette can change a colour by full material name or by kind: {"paint_body": Color.RED, "glow": Color.CYAN}.
## Palette keys ending in "2" (such as "skin_body2") set the second colour, used where the model's blue vertex mask is painted.

const DIR := "res://assets/models/"
const ALIAS := {
	"dark": "plastic", "gold": "brass", "bronze": "brass", "chrome": "steel", "iron": "metal", "stone": "rock", "fabric": "cloth",
	"wool": "canvas", "tooth": "bone", "horn": "bone", "claw": "bone", "shell": "chitin", "eye": "enamel", "ceramic": "enamel",
	"porcelain": "enamel", "crystal": "ice", "leafy": "leaf", "fin": "skin", "trim": "canvas",
}

static var _scenes := {}
static var _glass := {}
static var _kits := {}

static func has(id: String) -> bool:
	return ResourceLoader.exists(DIR + id + ".glb")

## Makes one copy of a model. opts are passed on to every material (see Surf.make), plus shadow (bool).
static func make(id: String, palette := {}, opts := {}) -> Node3D:
	if not _scenes.has(id):
		_scenes[id] = load(DIR + id + ".glb")
	var ps: PackedScene = _scenes[id]
	var n: Node3D = ps.instantiate()
	n.name = id.get_file().to_pascal_case()
	dress(n, palette, opts)
	return n

## Makes a model and puts it in the world in one go.
static func place(parent: Node, id: String, pos := Vector3.ZERO, yaw_deg := 0.0, scale := 1.0, palette := {}, opts := {}) -> Node3D:
	var n := make(id, palette, opts)
	n.position = pos
	n.rotation.y = deg_to_rad(yaw_deg)
	n.scale = Vector3.ONE * scale
	parent.add_child(n)
	return n

## The named part of a model (its origin is its hinge). Complains loudly if the model lost it.
static func part(root: Node, part_name: String) -> Node3D:
	var n := root.find_child(part_name, true, false) as Node3D
	if n == null:
		push_error("Model %s has no part called %s" % [root.name, part_name])
		n = Node3D.new()
		n.name = part_name
		root.add_child(n)
	return n

## Hangs one part of a many-part model on a node that a script moves (see tools/blender/bosses.py). Returns the mesh.
static func skin(parent: Node, id: String, part_name: String, palette := {}, pos := Vector3.ZERO) -> MeshInstance3D:
	if not _kits.has(id):
		var kit := make(id)
		_kits[id] = {}
		for n in kit.find_children("*", "MeshInstance3D", true, false):
			_kits[id][String(n.name)] = (n as MeshInstance3D).mesh
		kit.free()
	var m := MeshInstance3D.new()
	m.name = part_name.to_pascal_case()
	m.mesh = _kits[id].get(part_name)
	if m.mesh == null:
		push_error("Model %s has no part called %s" % [id, part_name])
	m.position = pos
	parent.add_child(m)
	dress(m, palette)
	return m

static func dress(root: Node, palette := {}, opts := {}) -> void:
	for mi in Surf.meshes(root):
		var m := mi as MeshInstance3D
		if m.mesh == null:
			continue
		for i in m.mesh.get_surface_count():
			var src := m.mesh.surface_get_material(i) as BaseMaterial3D
			if src:
				m.set_surface_override_material(i, material_for(src, palette, opts))
		if not opts.get("shadow", true):
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

static func material_for(src: BaseMaterial3D, palette: Dictionary, opts: Dictionary) -> Material:
	var name := src.resource_name
	var kind := name.get_slice("_", 0)
	var c: Color = palette.get(name, palette.get(kind, src.albedo_color))
	match kind:
		"glow":
			var e: float = src.emission_energy_multiplier if src.emission_enabled else 2.5
			return Surf.glow(c, palette.get(name + ":energy", e))
		"glass", "holo":
			return see_through(kind, c if c.a < 0.99 else Color(c, 0.42 if kind == "glass" else 0.5))
		"lens":
			return Surf.make("enamel", c, 0.06, 0.1, {"model": true, "wear": 0.0, "bump": 0.0, "vary": 0.0, "spec": 0.9})
	var o := {"model": true}
	for k in opts:
		if k != "shadow":
			o[k] = opts[k]
	if palette.has(name + "2") or palette.has(kind + "2"):
		o["tint2"] = palette.get(name + "2", palette.get(kind + "2", c))
	return Surf.make(ALIAS.get(kind, kind), c, src.roughness, src.metallic, o)

static func see_through(kind: String, c: Color) -> StandardMaterial3D:
	var key := kind + c.to_html()
	if _glass.has(key):
		return _glass[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if kind == "holo":
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	else:
		m.roughness = 0.05
		m.metallic = 0.1
		m.metallic_specular = 0.9
		m.rim_enabled = true
		m.rim = 0.8
		m.rim_tint = 0.3
	_glass[key] = m
	return m
