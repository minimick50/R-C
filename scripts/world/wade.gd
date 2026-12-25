class_name Wade
extends MultiMeshInstance3D
## What Jax does to the water he walks, jumps and swims in: rings that spread over it, and drops thrown up by his boots.

const MANY := 28
var him: Player
var _at := 0
var _t := 0.0
var _last := Vector3.INF
var _quiet := 0.0
var _in := false
var _fell := 0.0

static func add_to(p: Player) -> void:
	var w := Wade.new()
	w.him = p
	w.top_level = true
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	var q := PlaneMesh.new()
	q.size = Vector2(1, 1)
	mm.mesh = q
	mm.instance_count = MANY
	for i in MANY:
		mm.set_instance_custom_data(i, Color(-100.0, 1.0, 0.0, 0.0))
	w.multimesh = mm
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/ripple.gdshader")
	w.material_override = m
	w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	w.custom_aabb = AABB(Vector3.ONE * -5000.0, Vector3.ONE * 10000.0)
	p.add_child(w)
	p.model.stepped.connect(w._step)

func _ring(at: Vector3, wide: float, power: float, life := 1.5) -> void:
	multimesh.set_instance_transform(_at, Transform3D(Basis(), Vector3(at.x, Terrain.water_level, at.z)))
	multimesh.set_instance_custom_data(_at, Color(_t, life, wide, power))
	_at = (_at + 1) % MANY

func _process(delta: float) -> void:
	_t += delta
	var level := Terrain.water_level
	var p := him.global_position
	var was := _in
	_in = level > -50.0 and p.y < level + 0.05 and p.y > level - 3.0 and Terrain.height_at(p.x, p.z) < level
	if not _in:
		_fell = maxf(0.0, -him.velocity.y)
		return
	(material_override as ShaderMaterial).set_shader_parameter("now", _t)
	_quiet += delta
	if not was:
		_last = p
		var hard := clampf(_fell / 12.0, 0.0, 1.0)
		for k in 1 + int(hard * 2.9):
			_ring(p, 1.6 + 1.7 * k + 1.6 * hard, 0.42 + 0.16 * hard - 0.08 * k, 1.2 + 0.5 * k)
		if hard > 0.15:
			FX.splash(Vector3(p.x, level, p.z), int(8 + 26 * hard), 2.5 + 4.5 * hard)
			Sfx.play("foot_water", -8.0 + 8.0 * hard)
		return
	var gone := Vector2(p.x - _last.x, p.z - _last.z).length()
	if gone > 0.75 or _quiet > 1.1:
		var fast := clampf(gone / maxf(_quiet, 0.05) / 7.0, 0.0, 1.0)
		_ring(p, 1.5 + 1.3 * fast, 0.26 + 0.34 * fast, 1.5)
		_last = p
		_quiet = 0.0

func _step(run: float) -> void:
	if _in and run > 0.25 and not him.swimming:
		var f := him.model.global_basis.z
		FX.splash(Vector3(him.global_position.x, Terrain.water_level, him.global_position.z) + f * 0.3, int(4 + 6 * run), 1.6 + 1.8 * run)
