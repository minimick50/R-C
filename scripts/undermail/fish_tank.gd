class_name FishTank
extends Node3D
## The tank aboard the Tuppence. One of every kind of fish Jax has caught lives in it, and Pip has decorated.

const LONG := 2.3
const HIGH := 1.05
const DEEP := 0.78
const FLOOR := 0.8

var _swim: Array = []            # [node, phase, pace, depth, reach, how far to each side]
var _t := 0.0

static func make(room: Node3D, at: Vector3, yaw: float) -> FishTank:
	var f := FishTank.new()
	f.position = at
	f.rotation_degrees.y = yaw
	room.add_child(f)
	return f

func _ready() -> void:
	var wood := Build.mat(Color(0.36, 0.24, 0.16), 0.65, 0.0, 0.0, "planks_dark")
	var brass := Build.mat(Color(0.84, 0.63, 0.3), 0.3, 0.85)
	Build.box(self, Vector3(LONG + 0.12, FLOOR - 0.06, DEEP + 0.08), wood, Vector3(0, FLOOR * 0.5, 0))
	Build.box(self, Vector3(LONG + 0.22, 0.07, DEEP + 0.18), brass, Vector3(0, FLOOR - 0.02, 0))
	for k in 3:
		Build.box(self, Vector3(LONG / 3.0 - 0.08, FLOOR - 0.24, 0.03), Build.mat(Color(0.46, 0.32, 0.22), 0.6, 0.0, 0.0, "planks"),
			Vector3((k - 1) * LONG / 3.0, FLOOR * 0.48, DEEP * 0.5 + 0.045))
		Build.sphere(self, 0.028, brass, Vector3((k - 1) * LONG / 3.0, FLOOR * 0.66, DEEP * 0.5 + 0.075), Vector3.ONE, 10)
	var mid := FLOOR + HIGH * 0.5
	# Back, bed, water, glass
	Build.box(self, Vector3(LONG, HIGH, 0.02), Build.glow(Color(0.1, 0.36, 0.46), 0.5), Vector3(0, mid, -DEEP * 0.5 + 0.02))
	Build.box(self, Vector3(LONG, 0.08, DEEP), Build.mat(Color(0.86, 0.74, 0.54), 0.95, 0.0, 0.0, "dirt"), Vector3(0, FLOOR + 0.05, 0))
	var water := Build.box(self, Vector3(LONG - 0.02, HIGH - 0.14, DEEP - 0.03), Build.mat(Color(0.4, 0.82, 0.9, 0.16), 0.05, 0.1),
		Vector3(0, FLOOR + (HIGH - 0.14) * 0.5, 0))
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var top := Build.box(self, Vector3(LONG - 0.02, 0.012, DEEP - 0.03), Build.mat(Color(0.75, 0.95, 1.0, 0.45), 0.03, 0.2), Vector3(0, FLOOR + HIGH - 0.14, 0))
	top.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for x in [-1, 1]:
		for z in [-1, 1]:
			Build.box(self, Vector3(0.045, HIGH, 0.045), brass, Vector3(x * LONG * 0.5, mid, z * DEEP * 0.5))
	for z in [-1, 1]:
		Build.box(self, Vector3(LONG + 0.05, 0.05, 0.05), brass, Vector3(0, FLOOR + HIGH, z * DEEP * 0.5))
	Build.box(self, Vector3(LONG * 0.8, 0.07, 0.24), brass, Vector3(0, FLOOR + HIGH + 0.05, -0.08))
	Build.light(self, Vector3(0, FLOOR + HIGH - 0.1, 0.2), Color(0.7, 0.95, 1.0), 1.5, 2.6)
	# Pip's idea of what a fish likes
	for g in [[-0.86, -0.18, 0.13, Color(0.98, 0.5, 0.46)], [0.72, -0.22, 0.16, Color(0.72, 0.5, 0.9)], [0.95, 0.12, 0.09, Color(0.98, 0.72, 0.4)]]:
		Models.place(self, "ruins/coral_spire", Vector3(g[0], FLOOR + 0.08, g[1]), g[0] * 200.0, g[2],
			{"rock_stone": g[3], "brass_trim": (g[3] as Color).lightened(0.3)}, {"shadow": false})
	Models.place(self, "ruins/obelisk", Vector3(0.12, FLOOR + 0.07, -0.2), 20.0, 0.05, {}, {"shadow": false})
	Models.place(self, "dress/anchor", Vector3(-0.38, FLOOR + 0.1, 0.05), 50.0, 0.16, {}, {"shadow": false})
	for k in 7:
		Foliage.single(self, "grass_mint", Vector3(-1.0 + k * 0.33, FLOOR + 0.07, -0.26 + 0.1 * (k % 2)), 0.55 + 0.12 * (k % 3), k * 1.3)
	for k in 9:
		Build.sphere(self, 0.03 + 0.012 * (k % 3), Build.mat(Color.from_hsv(0.07 * k, 0.3, 0.85), 0.6),
			Vector3(-1.0 + k * 0.25, FLOOR + 0.1, 0.22 - 0.09 * (k % 3)), Vector3(1.2, 0.6, 1.0), 8)
	var i := 0
	for kind in Fish.all():
		if Fish.caught(kind[0]):
			_add(kind, i)
			i += 1
	if i == 0:
		var flag := Build.pivot(self, Vector3(0.45, FLOOR + 0.08, 0.05))
		Build.cyl(flag, 0.008, 0.42, wood, Vector3(0, 0.2, 0), Vector3.ZERO, -1.0, 6)
		Build.box(flag, Vector3(0.24, 0.14, 0.006), Build.mat(Color(0.97, 0.94, 0.86), 0.9), Vector3(0.12, 0.34, 0))
		var l := Build.label(flag, "VACANT", Vector3(0.12, 0.34, 0.008), Color(0.2, 0.3, 0.4), 20, false)
		l.outline_size = 0
		l.pixel_size = 0.0028

func _add(kind: Array, i: int) -> void:
	var big: float = 0.2 + 0.12 * clampf(float(kind[9]) / 140.0, 0.0, 1.0)
	var f := Fish.body(self, kind, big)
	for m in f.find_children("*", "MeshInstance3D", true, false):
		(m as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var low: bool = kind[2] in ["ray", "boot"]
	var depth := FLOOR + (0.2 + 0.05 * (i % 3) if low else 0.3 + fmod(i * 0.37, 0.52))
	_swim.append([f, i * 1.913, (0.24 + 0.1 * fmod(i * 0.61, 1.0)) * (1.0 if i % 2 else -1.0), depth, 0.62 + 0.28 * fmod(i * 0.43, 1.0),
		0.08 + 0.13 * fmod(i * 0.77, 1.0)])

func _process(delta: float) -> void:
	_t += delta
	for s in _swim:
		var a: float = s[1] + _t * s[2]
		var here := Vector3(sin(a) * s[4], s[3] + sin(_t * 0.7 + s[1]) * 0.03, sin(a * 2.0 + 0.6) * s[5])
		var b: float = a + 0.03 * signf(s[2])
		var there := Vector3(sin(b) * s[4], here.y, sin(b * 2.0 + 0.6) * s[5])
		var f: Node3D = s[0]
		f.position = here
		var go := there - here
		if go.length() > 0.0001:
			var size := f.scale.x
			f.rotation = Vector3(0, atan2(go.x, go.z) + sin(_t * 7.0 + s[1]) * 0.12, 0)
			f.scale = Vector3.ONE * size
