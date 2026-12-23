class_name WindStream
extends Node3D
## A river of air. Whoever opens the glider in it is carried along to its far end.

var curve := Curve3D.new()
var radius := 5.0
var speed := 19.0
var active := true
var length := 0.0
var _player: Player

static func make(parent: Node3D, pts: Array, opts := {}) -> WindStream:
	var s := WindStream.new()
	s.radius = opts.get("radius", 5.0)
	s.speed = opts.get("speed", 19.0)
	parent.add_child(s)
	for i in pts.size():
		var before: Vector3 = pts[maxi(i - 1, 0)]
		var after: Vector3 = pts[mini(i + 1, pts.size() - 1)]
		var t := (after - before) / 6.0
		s.curve.add_point(pts[i], -t, t)
	s.length = s.curve.get_baked_length()
	s._draw_air()
	s.set_active(opts.get("active", true))
	return s

func set_active(on: bool) -> void:
	active = on
	visible = on

func _draw_air() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := maxi(8, int(length / 3.0))
	for k in 9:
		var ang := k * TAU / 9.0 + 0.4
		var out := radius * (0.35 + 0.6 * fmod(k * 0.618, 1.0))
		var last := [Vector3.ZERO, Vector3.ZERO]
		for i in n + 1:
			var d := length * i / n
			var p := curve.sample_baked(d)
			var f := (curve.sample_baked(minf(d + 1.0, length)) - curve.sample_baked(maxf(d - 1.0, 0.0))).normalized()
			var side := f.cross(Vector3.UP).normalized()
			var up := side.cross(f)
			var a := ang + d * 0.02
			var o := side * cos(a) * out + up * sin(a) * out
			var w := (side * -sin(a) + up * cos(a)) * 0.13
			var now := [p + o - w, p + o + w]
			if i > 0:
				var u0 := length * (i - 1) / n
				var e0 := clampf(minf(u0, length - u0) / 9.0, 0.0, 1.0)
				var e1 := clampf(minf(d, length - d) / 9.0, 0.0, 1.0)
				for v in [[last[0], u0, 0.0, e0], [last[1], u0, 1.0, e0], [now[1], d, 1.0, e1], [last[0], u0, 0.0, e0],
						[now[1], d, 1.0, e1], [now[0], d, 0.0, e1]]:
					st.set_uv(Vector2(v[1], v[2]))
					st.set_uv2(Vector2(k / 9.0, 0))
					st.set_color(Color(1, 1, 1, v[3]))
					st.add_vertex(v[0])
			last = now
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/wind.gdshader")
	m.set_shader_parameter("speed", speed * 1.3)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

func _physics_process(_delta: float) -> void:
	if not active:
		return
	if _player == null:
		_player = get_tree().get_first_node_in_group("player") as Player
		return
	if not _player.gliding:
		return
	var at := _player.global_position + Vector3.UP * 0.9
	var s := curve.get_closest_offset(at)
	var mid := curve.sample_baked(s)
	if at.distance_to(mid) > radius or s > length - 1.0:
		return
	var f := (curve.sample_baked(minf(s + 1.5, length)) - mid).normalized()
	_player.wind = f * speed + (mid - at) * 1.3
