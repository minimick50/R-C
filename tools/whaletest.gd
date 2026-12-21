extends Node
var main
var t := 0.0
var w
const SHOTS := "/tmp/claude-0/s/611976034616/scratchpad/shots/"
func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://gale_isles_save.json"))
	main = load("res://main.tscn").instantiate()
	add_child(main)
	main.start_game()
func shot(n):
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(SHOTS + n)
func _process(d):
	t += d
	var m = main
	if t > 1.0 and not has_meta("a"):
		set_meta("a", 1)
		for c in m.get_children():
			if c.get_script() == m.WhaleScript: w = c
		m.player.global_position = Vector3(0, 3, 3)
		m._board_boat()
	if t > 1.5 and not has_meta("b"):
		set_meta("b", 1)
		m.boat.global_position = Vector3(-60, 0, -60)
		w.timer = 0.0
	if w and t > 1.6:
		var last = get_meta("mode", "")
		if w.mode != last:
			set_meta("mode", w.mode)
			print("t=%.1f whale mode=%s pos=%s dist=%.0f" % [t, w.mode, w.global_position, w.global_position.distance_to(m.boat.global_position)])
		var to = w.global_position - m.boat.global_position
		m.cam_rig.yaw = atan2(-to.x, -to.z)
		m.cam_rig.pitch = -0.03
		if w.mode == "surface" and w.timer < 7.0 and not has_meta("s"):
			set_meta("s", 1)
			m.fort_freed = true
			Input.action_press("spyglass")
		if has_meta("s") and not has_meta("s2") and m.cam_rig.zoom > 0.99:
			set_meta("s2", 1)
			shot("whale.png")
		if w.mode == "dive" and w.timer < 1.6 and not has_meta("s3"):
			set_meta("s3", 1); shot("whale_dive.png")
		if w.mode == "away" and t > 5: get_tree().quit()
		if t > 40: get_tree().quit()
