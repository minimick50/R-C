class_name CloudSea
extends Node3D
## The clouds below the two worlds that float: a sea of billows that rolls slowly by, and heaps standing up out of it. The sea is
## finest in the middle, where Jax is, and coarser towards the horizon.

const SPOKES := 288
const RINGS := 150
const REACH := 2600.0
const HEAPS := ["heap_a", "heap_b", "heap_c"]

var heaps: Array[Node3D] = []

## opts: level, tall, tile, drift; top, mid, low, haze (colours); sun (the light); count, near, far, small, big (the heaps);
## free: func(at: Vector2, radius: float) -> bool, whether a heap may stand there.
static func add_to(scene: Node3D, opts: Dictionary) -> CloudSea:
	var c := CloudSea.new()
	c.name = "CloudSea"
	scene.add_child(c)
	c._build(opts)
	return c

func _material(o: Dictionary, heap: bool) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/clouds.gdshader")
	m.set_shader_parameter("billows", preload("res://assets/textures/billows.png"))
	m.set_shader_parameter("heap", heap)
	for k in ["top", "mid", "low", "haze"]:
		m.set_shader_parameter(k + "_color", o[k])
	for k in ["tile", "tall", "level", "drift"]:
		m.set_shader_parameter(k, o[k])
	m.set_shader_parameter("sun_dir", (o["sun"] as Node3D).global_basis.z)
	return m

func _build(o: Dictionary) -> void:
	var verts := PackedVector3Array()
	var index := PackedInt32Array()
	verts.append(Vector3.ZERO)
	for r in RINGS:
		var t := float(r + 1) / RINGS
		var d := 330.0 * t + (REACH - 330.0) * pow(t, 4.0)
		for s in SPOKES:
			var a := (s + 0.5 * (r % 2)) * TAU / SPOKES
			verts.append(Vector3(cos(a) * d, 0, sin(a) * d))
	for s in SPOKES:
		index.append_array([0, 1 + s, 1 + (s + 1) % SPOKES])
	for r in RINGS - 1:
		for s in SPOKES:
			var a := 1 + r * SPOKES + s
			var b := 1 + r * SPOKES + (s + 1) % SPOKES
			index.append_array([a, a + SPOKES, b, b, a + SPOKES, b + SPOKES])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_INDEX] = index
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var sea := MeshInstance3D.new()
	sea.mesh = mesh
	sea.material_override = _material(o, false)
	sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sea.extra_cull_margin = float(o["tall"])
	add_child(sea)
	sea.position.y = o["level"]
	var rng := RandomNumberGenerator.new()
	rng.seed = 2024
	var mat := _material(o, true)
	var kinds: Array[Mesh] = []
	for id: String in HEAPS:
		var one := Models.make("sky/" + id)
		kinds.append((one.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh)
		one.free()
	var tries := 0
	while heaps.size() < int(o["count"]) and tries < int(o["count"]) * 6:
		tries += 1
		var a := rng.randf() * TAU
		var r: float = lerpf(o["near"], o["far"], pow(rng.randf(), 0.8))
		var size := rng.randf_range(o["small"], o["big"]) * (1.0 + r / 700.0)
		var p := Vector2(cos(a), sin(a)) * r
		if not (o["free"] as Callable).call(p, size * 1.2):
			continue
		var h := MeshInstance3D.new()
		h.mesh = kinds[heaps.size() % 3]
		h.material_override = mat
		h.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(h)
		h.position = Vector3(p.x, float(o["level"]) - size * rng.randf_range(0.02, 0.2), p.y)
		h.rotation.y = rng.randf() * TAU
		h.scale = Vector3(size, size * rng.randf_range(0.62, 0.95), size)
		heaps.append(h)
