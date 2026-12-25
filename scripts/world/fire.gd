class_name Fire
extends RefCounted
## A fire that looks like one: two cards of licking flame, one inside the other, and sparks if it is large. No light: whoever puts it up
## has a lamp there already, or can do without. Those with sparks can be heard.

const KINDS := {
	"warm": [Color(1.0, 0.93, 0.62), Color(1.0, 0.5, 0.1), Color(0.75, 0.12, 0.03)],
	"day": [Color(1.0, 0.8, 0.32), Color(1.0, 0.4, 0.05), Color(0.62, 0.07, 0.0)],
	"cold": [Color(0.93, 1.0, 1.0), Color(0.3, 0.78, 1.0), Color(0.1, 0.25, 0.85)],
	"violet": [Color(1.0, 0.93, 1.0), Color(0.72, 0.45, 1.0), Color(0.3, 0.1, 0.8)],
	"green": [Color(0.95, 1.0, 0.8), Color(0.35, 0.95, 0.5), Color(0.05, 0.45, 0.4)],
}
static var _mats := {}
static var _burning: Array = []   # [the fire, from how far off it is heard]

## tall and wide in metres; pos is the fire's foot.
static func put(parent: Node3D, pos: Vector3, tall: float, wide: float, kind := "warm", sparks := false) -> Node3D:
	var root := Node3D.new()
	parent.add_child(root)
	root.position = pos
	for k in 2:
		var size := Vector2(wide * 1.7, tall) * (1.0 if k == 0 else 0.62)
		var card := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = size
		q.center_offset = Vector3(0, size.y * 0.5, 0)
		card.mesh = q
		card.material_override = _mat(kind)
		card.position = Vector3(0, 0, 0.05 * k)
		card.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		card.visibility_range_end = 60.0 + tall * 40.0
		# Turned to the camera in the shader: it must not be left out because its thin side was looked at
		card.custom_aabb = AABB(Vector3(-size.x, 0, -size.x), Vector3(size.x * 2.0, size.y, size.x * 2.0))
		root.add_child(card)
	if sparks:
		var s := CPUParticles3D.new()
		s.amount = 9
		s.lifetime = 1.8
		s.direction = Vector3.UP
		s.spread = 16.0
		s.gravity = Vector3(0, 0.5, 0)
		s.initial_velocity_min = tall * 0.5
		s.initial_velocity_max = tall * 1.1
		s.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		s.emission_sphere_radius = wide * 0.3
		var bit := QuadMesh.new()
		bit.size = Vector2.ONE * 0.045
		s.mesh = bit
		s.material_override = FX.sprite("glow", KINDS[kind][1], 2.4)
		s.position.y = tall * 0.35
		root.add_child(s)
		_burning.append([root, 7.0 + tall * 3.0])
	return root

## The crackle of the nearest fire that burns, for somebody standing here. One sound for all of them, whose volume follows the way there: every 3D sound
## that plays has its volume renewed sixty times a second by the engine, which is what its one known fault feeds on (see PROGRESS.md, "Rare crash").
static func hear(from: Vector3) -> void:
	var near := 1.0
	_burning = _burning.filter(func(f): return is_instance_valid(f[0]))
	for f in _burning:
		if (f[0] as Node3D).is_visible_in_tree():
			near = minf(near, (f[0] as Node3D).global_position.distance_to(from) / float(f[1]))
	# Asked for again and again until it has died away
	if near < 1.0 or Sfx.has_loop("fire"):
		Sfx.loop("fire", "amb_fire", near < 1.0, snappedf(lerpf(-12.0, -40.0, pow(near, 0.8)), 1.0))

static func _mat(kind: String) -> ShaderMaterial:
	if not _mats.has(kind):
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/fire.gdshader")
		var c: Array = KINDS[kind]
		m.set_shader_parameter("heart", c[0])
		m.set_shader_parameter("body", c[1])
		m.set_shader_parameter("tip", c[2])
		if kind == "day":
			m.set_shader_parameter("power", 1.15)
			m.set_shader_parameter("cover", 0.85)
		_mats[kind] = m
	return _mats[kind]
