class_name CloudDome
extends MeshInstance3D
## Drifting painted clouds (and stars after dark) over a world. It follows the camera and never gets in the way.

const LOOKS := {   # cover, opacity, lit colour, shaded colour, speed, stars
	"jungle": [0.42, 0.92, Color(1.0, 0.98, 0.93), Color(0.6, 0.74, 0.86), 1.0, 0.0],
	"haven": [0.4, 0.92, Color(1.0, 0.97, 0.9), Color(0.6, 0.73, 0.86), 1.0, 0.0],
	"halcyon": [0.5, 0.8, Color(1.0, 0.86, 0.78), Color(0.72, 0.52, 0.72), 1.4, 0.15],
	"tessaly": [0.38, 0.65, Color(0.95, 0.98, 1.0), Color(0.6, 0.7, 0.85), 1.2, 0.25],
	"solenne": [0.24, 0.6, Color(1.0, 0.95, 0.84), Color(0.86, 0.74, 0.7), 0.7, 0.0],
	"embrys": [0.6, 0.7, Color(0.95, 0.42, 0.25), Color(0.3, 0.13, 0.2), 1.6, 0.35],
	"oriel": [0.44, 0.9, Color(1.0, 0.97, 0.95), Color(0.62, 0.78, 0.92), 0.9, 0.0],
	"kaldra": [0.4, 0.75, Color(1.0, 0.76, 0.56), Color(0.62, 0.36, 0.46), 1.1, 0.15],
	"meridian": [0.4, 0.75, Color(1.0, 0.72, 0.55), Color(0.36, 0.26, 0.5), 0.8, 0.9],
	"seren": [0.5, 0.95, Color(1.0, 0.99, 0.97), Color(0.7, 0.78, 0.95), 0.8, 0.0],
	"farthing": [0.46, 0.95, Color(1.0, 0.96, 0.87), Color(0.82, 0.7, 0.68), 0.9, 0.0],
	"jubilee": [0.42, 0.85, Color(1.0, 0.62, 0.62), Color(0.32, 0.26, 0.5), 0.8, 0.5],
	"vesper": [0.85, 0.85, Color(0.5, 0.5, 0.6), Color(0.2, 0.19, 0.28), 5.0, 0.0],
	"menu": [0.45, 0.85, Color(1.0, 0.8, 0.66), Color(0.75, 0.5, 0.6), 1.0, 0.2],
}
static var _noise: NoiseTexture2D

static func add_to(scene: Node) -> CloudDome:
	var id := String(scene.name).to_lower()
	if id == "verdance":
		id = "jungle"
	if not LOOKS.has(id) or scene.has_node("CloudDome"):
		return null
	var d := CloudDome.new()
	d.name = "CloudDome"
	scene.add_child(d)
	d._dress(LOOKS[id])
	if id == "vesper" and Game.flags.has("stormbreak"):
		d.change(0.32, Color(1.0, 0.9, 0.78), Color(0.66, 0.62, 0.74), 0.1)
	for l in scene.find_children("*", "DirectionalLight3D", true, false):
		d.material_override.set_shader_parameter("sun_dir", (l as Node3D).global_basis.z)
		break
	return d

func _dress(k: Array) -> void:
	if _noise == null:
		var f := FastNoiseLite.new()
		f.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		f.frequency = 0.012
		f.fractal_octaves = 4
		_noise = NoiseTexture2D.new()
		_noise.width = 256
		_noise.height = 256
		_noise.seamless = true
		_noise.noise = f
	var m := SphereMesh.new()
	m.radius = 620.0
	m.height = 1240.0
	m.radial_segments = 48
	m.rings = 24
	mesh = m
	var s := ShaderMaterial.new()
	s.shader = preload("res://shaders/sky_clouds.gdshader")
	s.render_priority = -100
	s.set_shader_parameter("noise", _noise)
	s.set_shader_parameter("cover", k[0])
	s.set_shader_parameter("opacity", k[1])
	s.set_shader_parameter("lit", k[2])
	s.set_shader_parameter("shade", k[3])
	s.set_shader_parameter("speed", k[4])
	s.set_shader_parameter("stars", k[5])
	material_override = s
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = 16000.0
	sorting_offset = -2000.0

## Clears or darkens the sky over a few seconds (Vesper's storm breaking).
func change(cover: float, lit: Color, shade: Color, seconds := 5.0) -> void:
	var m := material_override as ShaderMaterial
	var t := create_tween().set_parallel(true)
	t.tween_property(m, "shader_parameter/cover", cover, seconds)
	t.tween_property(m, "shader_parameter/lit", lit, seconds)
	t.tween_property(m, "shader_parameter/shade", shade, seconds)
	m.set_shader_parameter("speed", 1.0)

func _process(_delta: float) -> void:
	var c := get_viewport().get_camera_3d()
	if c:
		global_position = c.global_position
