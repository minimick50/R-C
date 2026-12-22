class_name Updraft
extends Node3D
## A column of rising air over a vent in the rock. Jax rides it with the Gust Glider: open the glider
## (hold jump in the air) inside the column and it carries him up to its top, where he hangs until he
## glides off. The player reads "updraft" nodes by group; this node only draws the column.

var radius := 3.2
var height := 24.0
var active := true
var tint := Color(0.55, 0.9, 1.0)

var _base: MeshInstance3D
var _column: MeshInstance3D
var _rings: Array[MeshInstance3D] = []
var _streaks: Array[MeshInstance3D] = []
var _t := 0.0

func _ready() -> void:
	add_to_group("updraft")
	var rock := Build.mat(Color(0.32, 0.27, 0.26), 0.9)
	Build.cyl(self, radius + 0.9, 0.5, rock, Vector3(0, 0.1, 0), Vector3.ZERO, radius + 1.3, 14)
	Build.cyl(self, radius * 0.75, 0.2, Build.mat(Color(0.08, 0.08, 0.1), 0.9), Vector3(0, 0.3, 0), Vector3.ZERO, -1.0, 14)
	for k in 6:
		var a := k * TAU / 6.0
		Build.box(self, Vector3(0.3, 0.15, radius * 1.4), Build.mat(Color(0.5, 0.52, 0.55), 0.4, 0.6), Vector3(0, 0.42, 0), Vector3(0, rad_to_deg(a), 0))
	_base = Build.torus(self, radius - 0.15, radius, Build.glow(tint, 3.0), Vector3(0, 0.45, 0))
	_base.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_column = Build.cyl(self, radius, height, Build.glow(Color(tint.r, tint.g, tint.b, 0.07), 0.6), Vector3(0, height * 0.5, 0), Vector3.ZERO, radius * 0.85, 16)
	_column.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for k in 5:
		var r := Build.torus(self, radius * 0.86, radius * 0.92, Build.glow(Color(tint.r, tint.g, tint.b, 0.5), 2.0), Vector3(0, k * height / 5.0, 0))
		r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_rings.append(r)
	for k in 8:
		var a := k * TAU / 8.0
		var s := Build.box(self, Vector3(0.06, 2.2, 0.06), Build.glow(Color(1, 1, 1, 0.45), 2.0), Vector3(cos(a) * radius * 0.6, (k * 0.37) * height, sin(a) * radius * 0.6))
		s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_streaks.append(s)
	set_active(active)

func set_active(on: bool) -> void:
	active = on
	if _column == null:
		return
	_column.visible = on
	for r in _rings:
		r.visible = on
	for s in _streaks:
		s.visible = on
	_base.material_override = null if on else Build.mat(Color(0.25, 0.3, 0.32), 0.8)

func top_position() -> Vector3:
	return global_position + Vector3.UP * height

func _process(delta: float) -> void:
	if not active:
		return
	_t += delta
	for k in _rings.size():
		var y := fmod(_t * 6.0 + k * height / _rings.size(), height)
		_rings[k].position.y = y
		_rings[k].scale = Vector3.ONE * (1.0 - y / height * 0.15)
	for k in _streaks.size():
		var y2 := fmod(_t * 11.0 + k * height * 0.37, height)
		_streaks[k].position.y = y2
		var a := k * TAU / 8.0 + _t * 1.4
		_streaks[k].position.x = cos(a) * radius * 0.6
		_streaks[k].position.z = sin(a) * radius * 0.6
