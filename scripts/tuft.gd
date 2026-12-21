extends Node3D
## A tuft of grass. Cut it with your sword, sometimes there's something inside!

const Toon = preload("res://scripts/toon.gd")

static var TUFT_MESH := _make_mesh()

var main: Node
var size := 0.4
var color := Color(0.36, 0.68, 0.26)


func _ready() -> void:
	add_to_group("hittable")
	var mi := Toon.add(self, TUFT_MESH, color, Vector3(0, 0.22, 0), Vector3.ZERO, Vector3.ONE, false)
	mi.material_override = Toon.mat_double_sway([color, color.lightened(0.08), color.lerp(Color(0.55, 0.72, 0.28), 0.45)][absi(hash(position)) % 3], 0.3, -0.22)
	mi.scale = Vector3.ONE * (0.85 + (absi(hash(position)) % 7) * 0.06)
	mi.visibility_range_end = 90.0
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func hit(_dir: Vector3, _dmg: int) -> void:
	remove_from_group("hittable")
	main.spawn_burst(global_position + Vector3.UP * 0.3, color.lightened(0.2), 8, 0.08)
	var r := randf()
	if r < 0.06 and main.player.health < main.player.max_health:
		main.spawn_pickup("heart", 1, global_position + Vector3.UP * 0.5, true)
	elif r < 0.2:
		main.spawn_pickup("glass", 1, global_position + Vector3.UP * 0.5, true)
	queue_free()


static func _make_mesh() -> Mesh:
	# Curved, tapering blades merged into one mesh (one draw call per tuft).
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var blades := [[0.0, 0.62, 0.05], [0.9, 0.5, 0.26], [1.9, 0.56, 0.22], [2.8, 0.42, 0.34], [3.6, 0.6, 0.18], [4.5, 0.46, 0.3], [5.4, 0.52, 0.28]]
	var steps := 4
	for b in blades:
		var a: float = b[0]
		var dir := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-dir.z, 0, dir.x)
		var rings: Array = []
		for k in steps + 1:
			var t := float(k) / steps
			var c: Vector3 = dir * (0.05 + b[2] * t * t) + Vector3(0, -0.24 + b[1] * (t - 0.16 * t * t), 0)
			var w := 0.062 * (1.0 - t * t) + 0.002
			rings.append([c + side * w, c + dir * w * 0.7 + Vector3(0, w * 0.4, 0), c - side * w, c - dir * w * 0.5])
		for k in steps:
			for i in 4:
				var j := (i + 1) % 4
				var nrm: Vector3 = (((rings[k][i] + rings[k][j]) - (rings[k][0] + rings[k][2])).normalized() * 0.6 + Vector3.UP * 0.8).normalized()
				for v in [rings[k][i], rings[k + 1][i], rings[k + 1][j], rings[k][i], rings[k + 1][j], rings[k][j]]:
					st.set_normal(nrm)
					st.add_vertex(v)
	return st.commit()
