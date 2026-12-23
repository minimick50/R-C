class_name Woolly
extends Node3D
## A woolly: a small cloud on six legs. It grazes, runs away from anybody who comes close, and stays put once it is in its pen.
## Land on one and it is as good as a trampoline.

signal home(who: Woolly)

const SHY := 8.5

var pen := Vector3.ZERO
var pen_r := 7.0
var penned := false
var land: Frontier
var _model: Node3D
var _parts := {}
var _vel := Vector3.ZERO
var _wish := Vector3.ZERO
var _think := 0.0
var _step := 0.0
var _bleat := 4.0
var _player: Player

static func make(parent: Frontier, pos: Vector3, p_pen: Vector3, r: float, tint := Color(0.96, 0.94, 0.9)) -> Woolly:
	var s := Woolly.new()
	s.land = parent
	s.pen = p_pen
	s.pen_r = r
	parent.add_child(s)
	s.global_position = pos
	s.add_to_group("woolly")
	s._model = Models.place(s, "outlands/woolly", Vector3.ZERO, randf() * 360.0, 1.15, {"canvas_sail": tint})
	for k in ["head", "legs_a", "legs_b"]:
		s._parts[k] = s._model.find_child(k, true, false)
	var b := Bouncer.make(s, pos + Vector3.UP * 1.35, 0.95, 12.5)
	b.shape = s._model
	b.on_bounce = func():
		Sfx.play_at("pip_chirp", s.global_position, -2.0, 0.55)
	s._think = randf() * 3.0
	return s

func _process(delta: float) -> void:
	if _player == null:
		_player = get_tree().get_first_node_in_group("player") as Player
		return
	var me := global_position
	var from := (me - _player.global_position) * Vector3(1, 0, 1)
	var far := from.length()
	if far > 120.0:
		return
	_think -= delta
	if _think <= 0.0:
		_think = randf_range(2.0, 6.0)
		var a := randf() * TAU
		_wish = Vector3(cos(a), 0, sin(a)) * (0.9 if randf() < 0.45 else 0.0)
	var want := _wish
	var to_pen := (pen - me) * Vector3(1, 0, 1)
	if penned:
		if to_pen.length() > pen_r * 0.7:
			want = to_pen.normalized() * 1.2
	else:
		if far < SHY:
			want = from / maxf(far, 0.1) * lerpf(7.5, 3.5, far / SHY)
			_bleat -= delta * 2.0
		if to_pen.length() < pen_r + 9.0:
			want += to_pen.normalized() * 2.2
		var l := land.p.local(me.x, me.z)
		if land.p.rim(l.x, l.y) > 0.76:
			var c := land.p.world_at(0, 0)
			want += Vector3(c.x - me.x, 0, c.y - me.z).normalized() * 9.0
		if to_pen.length() < pen_r - 1.0:
			penned = true
			home.emit(self)
	for o in get_tree().get_nodes_in_group("woolly"):
		var d: Vector3 = (me - (o as Node3D).global_position) * Vector3(1, 0, 1)
		if o != self and d.length() < 1.8 and d.length() > 0.01:
			want += d.normalized() * (1.8 - d.length()) * 2.5
	# Not into the water
	var ahead := me + want.normalized() * 2.0
	if Terrain.height_at(ahead.x, ahead.z) < maxf(Terrain.water_level + 0.5, -20.0):
		want = want.rotated(Vector3.UP, 1.9)
	_vel = _vel.lerp(want, clampf(delta * 5.0, 0.0, 1.0))
	var v := _vel.length()
	me += _vel * delta
	_step += delta * (2.0 + v * 2.6)
	var hop := absf(sin(_step)) * clampf(v * 0.06, 0.0, 0.34)
	global_position = Vector3(me.x, Terrain.height_at(me.x, me.z) + hop, me.z)
	if v > 0.3:
		_model.rotation.y = lerp_angle(_model.rotation.y, atan2(_vel.x, _vel.z), clampf(delta * 7.0, 0.0, 1.0))
	var swing := sin(_step) * clampf(v * 0.16, 0.0, 0.7)
	(_parts["legs_a"] as Node3D).rotation.x = swing
	(_parts["legs_b"] as Node3D).rotation.x = -swing
	(_parts["head"] as Node3D).rotation.x = lerpf((_parts["head"] as Node3D).rotation.x, 0.0 if v > 0.5 else 0.55 + sin(_step * 1.7) * 0.12,
		clampf(delta * 3.0, 0.0, 1.0))
	_bleat -= delta
	if _bleat < 0.0:
		_bleat = randf_range(5.0, 14.0)
		if far < 30.0:
			Sfx.play_at("pip_chirp", global_position, -9.0, randf_range(0.42, 0.55))
