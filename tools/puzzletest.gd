extends Node
var main
var t := 0.0
var phase := 0
var out := "/tmp/claude-0/s/611976034616/scratchpad/shots/"
func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://gale_isles_save.json"))
	main = load("res://main.tscn").instantiate()
	add_child(main)
	main.start_game()
	for e in get_tree().get_nodes_in_group("enemies"): e.queue_free()
	main.player.global_position = Vector3(105, 0, -50) + Vector3(1.3, 4.5, -0.7)
	main.cam_rig.yaw = -2.2
	main.cam_rig.snap()
func _physics_process(d):
	t += d
	var p = main.player
	if phase == 0:
		# ride updraft, then steer toward the spire once high
		if p.global_position.y > 16.0:
			phase = 1
	elif phase == 1:
		var target = Vector3(105 - 2, 0, -50 + 2)
		var to = target - p.global_position; to.y = 0
		p.velocity.x = to.normalized().x * 6; p.velocity.z = to.normalized().z * 6
		if abs(t - 3.0) < d: snap("updraft")
	if int(t*2) != int((t-d)*2): print("%.1f pos=%s pearls=%d" % [t, p.global_position, main.pearls])
	if t > 7 and phase < 5:
		phase = 5
		# puzzle test
		var crystals = get_tree().get_nodes_in_group("hittable").filter(func(n): return n.get_script() == load("res://scripts/crystal.gd"))
		print("crystals=", crystals.size())
		for c in crystals: c.hit(Vector3.ZERO, 1)
		p.global_position = Vector3(25, 5, 140) + Vector3(0, 0, 5)
	if t > 9 and phase == 5:
		phase = 6
		var to = Vector3(25, 3.8, 140) - p.global_position
		print("walking to pedestal")
	if phase == 6:
		var to = Vector3(25, 0, 140) - p.global_position; to.y = 0
		if to.length() > 0.5:
			p.velocity.x = to.normalized().x * 6; p.velocity.z = to.normalized().z * 6
	if t > 12: print("end pearls=%d" % main.pearls); get_tree().quit()
func snap(n):
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out + n + ".png")
