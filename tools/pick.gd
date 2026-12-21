extends Node
## Dev-only: lists what is under pixel SX,SY. Args after "--": tx ty tz yaw dist up (as tools/cam.gd)
var main
var cam: Camera3D
var t := 0.0
func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://gale_isles_save.json"))
	main = load("res://main.tscn").instantiate()
	add_child(main)
	main.start_game()
	main.tod = 0.42
	var a := OS.get_cmdline_user_args()
	var target := Vector3(float(a[0]), float(a[1]), float(a[2]))
	main.player.global_position = target + Vector3(0, 2, 0)
	cam = Camera3D.new()
	cam.fov = 55.0
	main.add_child(cam)
	var yaw := float(a[3])
	cam.global_position = target + Vector3(sin(yaw), 0, cos(yaw)) * float(a[4]) + Vector3(0, float(a[5]), 0)
	cam.look_at(target)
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
		if hit != null and o.distance_to(hit) < 900.0:
			var par = gi.get_parent()
			print("HIT ", snappedf(o.distance_to(hit), 0.1), " ", gi.get_class(), " ", gi.name, " at ", gi.global_position.snapped(Vector3.ONE * 0.1), " size ", bb.size.snapped(Vector3.ONE * 0.1), " par=", par.name, " ", par.get_script().resource_path if par.get_script() else "", " gp=", par.get_parent().name, " ", par.get_parent().get_script().resource_path if par.get_parent().get_script() else "", " mesh=", gi.mesh.get_class() if gi is MeshInstance3D else "", " col=", gi.material_override.get_shader_parameter("albedo") if gi.material_override is ShaderMaterial else (gi.material_override.albedo_color if gi.material_override else ""))
	get_tree().quit()
