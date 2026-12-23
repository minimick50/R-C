class_name Ward
extends RefCounted
## Energy shields: the Krell's barriers, hardlight bubbles and force-field gates all look and answer alike.

static func paint(color: Color, cell := 0.9, strength := 1.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/shield.gdshader")
	m.set_shader_parameter("color", Color(color, 1.0))
	m.set_shader_parameter("cell", cell)
	m.set_shader_parameter("strength", strength)
	return m

static func bubble(parent: Node, radius: float, color: Color, pos: Vector3, squash := Vector3.ONE, cell := 0.9) -> MeshInstance3D:
	var b := Build.sphere(parent, radius, paint(color, cell), pos, squash, 48)
	b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return b

## A shot from `from` lands on it: a flash and a ripple on the side it came from.
static func struck(b: MeshInstance3D, from: Vector3) -> void:
	if not b.is_visible_in_tree():
		return
	var way := b.to_local(from)
	if way.length() < 0.01:
		return
	var on := way.normalized() * b.get_aabb().size.x * 0.5 * b.global_basis.get_scale()
	var slot: int = (int(b.get_meta("struck", 0)) + 1) % 4
	b.set_meta("struck", slot)
	var m := b.material_override as ShaderMaterial
	b.create_tween().tween_method(func(age: float): m.set_shader_parameter("hit%d" % slot, Vector4(on.x, on.y, on.z, age)), 0.0, 1.0, 1.0)

## The cells light up one after another.
static func up(b: MeshInstance3D) -> void:
	b.visible = true
	_open(b, 0.0, 1.0, 0.6)

## The cells go out one after another, and then it is gone.
static func down(b: MeshInstance3D) -> void:
	if b.visible:
		_open(b, 1.0, 0.0, 0.45).tween_callback(func(): b.visible = false)

static func _open(b: MeshInstance3D, a: float, z: float, time: float) -> Tween:
	var old = b.get_meta("opening", null)
	if old is Tween and old.is_valid():
		old.kill()
	var t := b.create_tween()
	b.set_meta("opening", t)
	t.tween_method(func(v: float): (b.material_override as ShaderMaterial).set_shader_parameter("open", v), a, z, time)
	return t
