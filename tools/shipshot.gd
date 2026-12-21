extends Node
## Dev-only: portraits of each ship type, frozen in place.
var main
var shot_cam: Camera3D
const SHOTS := "/tmp/claude-0/s/611976034616/scratchpad/shots/"
func snap(n: String, target: Vector3, yaw: float, dist: float) -> void:
	main.player.global_position = target + Vector3(0, 30, 0)
	main.player.velocity = Vector3.ZERO
	var cam: Camera3D = shot_cam
	cam.global_position = target + Vector3(sin(yaw), 0.35, cos(yaw)) * dist + Vector3(0, 2, 0)
	cam.look_at(target + Vector3(0, 2, 0))
	await get_tree().create_timer(0.6).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(SHOTS + "ship_" + n + ".png")
func _ready():
	var tag: String = OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() > 0 else "x"
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://gale_isles_save.json"))
	main = load("res://main.tscn").instantiate()
	add_child(main)
	main.start_game()
	main.tod = 0.42
	await get_tree().create_timer(1.0).timeout
	main.hud.visible = false
	shot_cam = Camera3D.new()
	shot_cam.fov = 60.0
	main.add_child(shot_cam)
	shot_cam.make_current()
	var base := Vector3(60, 0, 210)
	var s = main.SloopScript.new()
	s.main = main
	s.position = base
	main.add_child(s)
	s.set_physics_process(false)
	await snap("sloop_" + tag, base, 2.3, 13.0)
	s.queue_free()
	var c = main.CaptainShipScript.new() if "CaptainShipScript" in main else null
	if c:
		c.main = main
		var w: Dictionary = main.WANTED.values()[0] if main.WANTED is Dictionary else main.WANTED[0]
		for k in ["wanted_id", "captain_name", "ship_name", "sail_color", "hp_max", "volley"]:
			pass
		c.position = base
		main.add_child(c)
		c.set_physics_process(false)
		await snap("captain_" + tag, base, 2.0, 17.0)
		c.queue_free()
	var m = main.MerchantShipScript.new() if "MerchantShipScript" in main else null
	if m:
		m.main = main
		m.position = base
		main.add_child(m)
		m.set_physics_process(false)
		m.set_process(false)
		await snap("merchant_" + tag, base, 2.3, 16.0)
		m.queue_free()
	var g = main.GhostshipScript.new() if "GhostshipScript" in main else null
	if g:
		g.main = main
		g.position = base
		main.add_child(g)
		g.set_physics_process(false)
		g.set_process(false)
		g.visual.position.y = 0.0
		await snap("ghost_" + tag, base, 2.3, 16.0)
	var f = main.FlagshipScript.new()
	f.main = main
	f.position = base + Vector3(0, 0, -40)
	main.add_child(f)
	await snap("flag_" + tag, base + Vector3(0, 0, -40), 2.3, 34.0)
	await snap("flagbow_" + tag, base + Vector3(0, 1.0, -56), PI - 0.9, 9.0)
	get_tree().quit()
