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
	mi.material_override = Toon.mat_sway(color, 0.3, -0.22)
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
	# Three little blades merged into one mesh (one draw call per tuft).
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 3:
		var a := i * TAU / 3.0
		var base := Vector3(cos(a) * 0.1, -0.22, sin(a) * 0.1)
		var tip := Vector3(cos(a) * 0.22, 0.3, sin(a) * 0.22)
		for k in 4:
			var b0 := k * TAU / 4.0
			var b1 := (k + 1) * TAU / 4.0
			var p0 := base + Vector3(cos(b0), 0, sin(b0)) * 0.12
			var p1 := base + Vector3(cos(b1), 0, sin(b1)) * 0.12
			var n := (p0 - tip).cross(p1 - tip).normalized()
			if n.y < 0.0:
				n = -n
			st.set_normal(n)
			st.add_vertex(tip)
			st.add_vertex(p1)
			st.add_vertex(p0)
	return st.commit()
