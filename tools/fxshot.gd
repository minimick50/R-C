extends Node
const FXS = preload("res://scripts/fx.gd")
## Dev-only: frames of a blast and a hit burst. Arg after "--": name
var main
var cam: Camera3D
var t := 0.0
var shots := [0.02, 0.06, 0.12, 0.25, 0.45, 0.8]
var fired := false
var k := 0
var frame := 0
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
	main.hud.visible = false
	if not fired:
		t += d
		if t > 2.0:
			fired = true
			t = 0.0
			Engine.time_scale = 0.1
			main.spawn_burst(Vector3(1.5, 2.2, 3), Color(1.0, 0.75, 0.3), 36, 0.35)
			main.spawn_burst(Vector3(1.5, 2.7, 3), Color(0.35, 0.33, 0.35), 24, 0.45)
			main.spawn_burst(Vector3(5.5, 2.8, 4), Color(0.9, 0.3, 0.3), 10, 0.12)
		return
	t += d
	if k < shots.size() and t >= shots[k]:
		k += 1
		var nstar := 0
		for c in main.get_children():
			if c is MeshInstance3D and c.mesh == FXS._star:
				nstar += 1
				print("star ", c.global_position, " ", c.scale, " tr ", c.transparency)
		print("shot ", k, " stars ", nstar)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("/tmp/claude-0/s/611976034616/scratchpad/shots/fx_%d.png" % k)
		if k == shots.size():
			get_tree().quit()
