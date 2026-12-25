class_name Water
## What every sheet of water in the game is made of, and how high it stands where somebody asks.

static var _noise: NoiseTexture2D

## Turns a mesh into water. `clear`: how far one sees into it, 1 is ordinary, 2 twice as far.
static func make(mi: MeshInstance3D, clear := 1.0, shallow := Color(0.18, 0.62, 0.62, 0.75), deep := Color(0.05, 0.25, 0.32, 0.9)) -> void:
	if _noise == null:
		_noise = NoiseTexture2D.new()
		_noise.seamless = true
		var fn := FastNoiseLite.new()
		fn.frequency = 0.02
		_noise.noise = fn
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/water.gdshader")
	m.set_shader_parameter("wave_noise", _noise)
	m.set_shader_parameter("clear", clear)
	m.set_shader_parameter("shallow", shallow)
	m.set_shader_parameter("deep", deep)
	m.render_priority = -1       # before whatever floats on it: rings, drops, glass
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.add_to_group("water_sheet")

## How high the water stands over the ground at this place, and minus infinity where there is none.
static func level_at(p: Vector3) -> float:
	var tree := Engine.get_main_loop() as SceneTree
	for s: MeshInstance3D in tree.get_nodes_in_group("water_sheet"):
		var box := s.get_aabb()
		var by := p - s.global_position
		if by.x < box.position.x or by.z < box.position.z or by.x > box.end.x or by.z > box.end.z:
			continue
		var level := s.global_position.y + box.position.y
		if absf(p.y - level) < 4.0 and Terrain.height_at(p.x, p.z) < level:
			return level
	return -INF
