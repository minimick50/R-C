extends Node
var main
var cam: Camera3D
var t := 0.0
func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://gale_isles_save.json"))
	main = load("res://main.tscn").instantiate()
	add_child(main)
	main.start_game()
	main.tod = 0.42
	main.player.global_position = Vector3(8, 1.9, 6)
	cam = Camera3D.new()
	cam.fov = 50.0
	main.add_child(cam)
	cam.global_position = Vector3(3, 4.2, 12)
	cam.look_at(Vector3(3, 2.4, 3))
	cam.make_current()
func _process(d):
	t += d
	if t < 1.0:
		return
	set_process(false)
	var px := Vector2(float(OS.get_environment("SX")), float(OS.get_environment("SY")))
	var o := cam.project_ray_origin(px)
	var n := cam.project_ray_normal(px)
	for gi in main.find_children("*", "GeometryInstance3D", true, false):
		if not gi.is_visible_in_tree():
			continue
		var bb: AABB = gi.global_transform * gi.get_aabb()
		var hit = bb.intersects_ray(o, n)
		if hit != null and o.distance_to(hit) < 60.0:
			var par = gi.get_parent()
			print("HIT ", snappedf(o.distance_to(hit), 0.1), " ", gi.get_class(), " ", gi.name, " at ", gi.global_position.snapped(Vector3.ONE * 0.1), " size ", bb.size.snapped(Vector3.ONE * 0.1), " par=", par.name, " ", par.get_script().resource_path if par.get_script() else "", " gp=", par.get_parent().name, " ", par.get_parent().get_script().resource_path if par.get_parent().get_script() else "", " mesh=", gi.mesh.get_class() if gi is MeshInstance3D else "", " col=", gi.material_override.get_shader_parameter("albedo") if gi.material_override is ShaderMaterial else (gi.material_override.albedo_color if gi.material_override else ""))
	get_tree().quit()
