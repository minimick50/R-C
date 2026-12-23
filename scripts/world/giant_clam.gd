class_name GiantClam
extends Node3D
## A clam as big as a table. It yawns, shivers, and snaps shut. There is a pearl to be had while it is open; anybody still
## leaning in when it shuts is spat out again. Shut, it is as good as a trampoline.

signal taken(who: GiantClam)

const R := 1.25
const OPEN := 2.8
const SHIVER := 0.55
const SHUT := 2.1
const YAWN := 0.6
const WIDE := 0.95               # radians

static var _valve: ArrayMesh

var full := true
var _t := 0.0
var _lid: Node3D
var _pearl: Node3D
var _spring: Bouncer
var _player: Player
var _was := false

static func make(parent: Node3D, pos: Vector3, yaw: float, tint: Color, lip: Color, start: float, p_full: bool) -> GiantClam:
	var c := GiantClam.new()
	c.full = p_full
	c._t = start
	parent.add_child(c)
	c.global_position = pos
	c.rotation.y = yaw
	c._build(tint, lip)
	return c

func _build(tint: Color, lip: Color) -> void:
	if _valve == null:
		_valve = _make_valve()
	var mats := [Build.mat(tint, 0.75, 0.0, 0.0, "stone"), Build.mat(Color(1.0, 0.86, 0.9), 0.22, 0.2, 0.12), Build.mat(lip, 0.35, 0.1, 0.35)]
	var low := MeshInstance3D.new()
	low.mesh = _valve
	low.scale = Vector3(1, -1, 1)
	add_child(low)
	_lid = Build.pivot(self, Vector3(0, 0, -R * 0.94))
	var top := MeshInstance3D.new()
	top.mesh = _valve
	top.position = Vector3(0, 0.02, R * 0.94)
	_lid.add_child(top)
	for m in [low, top]:
		for i in 3:
			m.set_surface_override_material(i, mats[i])
	_pearl = Build.pivot(self, Vector3(0, -0.02, 0.2))
	Build.sphere(_pearl, 0.25, Tidelands.m_pearl(), Vector3.ZERO, Vector3.ONE, 20)
	Build.light(_pearl, Vector3(0, 0.5, 0.2), Color(1.0, 0.9, 0.85), 1.3, 4.5)
	_pearl.visible = full
	var body := StaticBody3D.new()
	add_child(body)
	Build.collider_cyl(body, R * 0.86, 0.6, Vector3(0, -0.3, 0))
	_spring = Bouncer.make(self, global_position + Vector3.UP * 0.62, R * 0.95, 13.5)
	_spring.shape = top

## One ribbed half of a shell, hollow, with a wavy lip: outside, inside, lip.
static func _make_valve() -> ArrayMesh:
	var out := ArrayMesh.new()
	var rings := 9
	var steps := 72
	var place := func(k: int, i: int, inside: bool) -> Vector3:
		var a := k * TAU / steps
		var u := float(i) / rings
		var p := Vector2(sin(a), cos(a)) * R * u
		var far := p + Vector2(0, R)
		var rib := cos(atan2(far.x, far.y) * 13.0) * clampf(far.length() / (2.0 * R), 0.0, 1.0)
		p *= 1.0 + 0.055 * rib * u
		var y := 0.62 * pow(1.0 - u * u, 0.62) + rib * 0.045 * sqrt(u)
		if inside:
			y = maxf(0.0, y * 0.86 - 0.02)
			p *= 0.93
		return Vector3(p.x, y, p.y)
	for layer in 3:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for k in steps:
			if layer < 2:
				var inside: bool = layer == 1
				for i in rings:
					var a: Vector3 = place.call(k, i, inside)
					var b: Vector3 = place.call(k + 1, i, inside)
					var c: Vector3 = place.call(k + 1, i + 1, inside)
					var d: Vector3 = place.call(k, i + 1, inside)
					for v in ([a, d, c, a, c, b] if inside else [a, c, d, a, b, c]):
						st.add_vertex(v)
			else:
				var wave := func(j: int) -> float: return 0.07 + sin(j * TAU / steps * 11.0) * 0.05
				var a: Vector3 = place.call(k, rings, false)
				var b: Vector3 = place.call(k + 1, rings, false)
				var c: Vector3 = place.call(k + 1, rings - 2, true)
				var d: Vector3 = place.call(k, rings - 2, true)
				a.y = wave.call(k)
				b.y = wave.call(k + 1)
				c.y = wave.call(k + 1) + 0.05
				d.y = wave.call(k) + 0.05
				for v in [a, c, b, a, d, c, a, b, c, a, c, d]:
					st.add_vertex(v)
		st.index()
		st.generate_normals()
		st.commit(out)
	return out

func is_open() -> bool:
	return _t < OPEN

func _process(delta: float) -> void:
	if _player == null:
		_player = get_tree().get_first_node_in_group("player") as Player
		return
	var to := _player.global_position - global_position
	if to.length_squared() > 6400.0:
		return
	_t = fmod(_t + delta, OPEN + SHUT + YAWN)
	var gape := 1.0
	if _t < OPEN:
		if _t > OPEN - SHIVER:
			gape = 1.0 + sin(_t * 70.0) * 0.05
	elif _t < OPEN + SHUT:
		gape = maxf(0.0, 1.0 - (_t - OPEN) * 9.0)
	else:
		gape = smoothstep(0.0, 1.0, (_t - OPEN - SHUT) / YAWN)
	_lid.rotation.x = -gape * WIDE
	_spring.process_mode = Node.PROCESS_MODE_INHERIT if gape < 0.25 else Node.PROCESS_MODE_DISABLED
	var flat := Vector2(to.x, to.z).length()
	var near := flat < 1.75 and to.y > -1.3 and to.y < 1.5
	var open_now := is_open()
	if _was and not open_now and to.length() < 40.0:
		Sfx.play_at("mach_door_hydraulic", global_position, -9.0, 1.9)
		if flat < 1.45 and to.y > -0.8 and to.y < 1.3:
			_spit(to)
	_was = open_now
	if full and near and gape > 0.6 and not _player.dead:
		full = false
		_pearl.visible = false
		FX.flash(global_position + Vector3.UP * 0.5, Color(1.0, 0.9, 0.9), 2.0, 0.3)
		Sfx.play_at("crystal", global_position, 0.0, 1.3)
		taken.emit(self)

func _spit(to: Vector3) -> void:
	var away := Vector3(to.x, 0, to.z).normalized() if Vector2(to.x, to.z).length() > 0.1 else global_basis.z
	_player.bounce(away * 7.0 + Vector3.UP * 10.0)
	FX.ring(global_position + Vector3.UP * 0.3, Color(0.7, 0.95, 1.0), 2.4, 0.35)
	Sfx.play_at("jax_jump_spring", global_position, 0.0, 0.6)
