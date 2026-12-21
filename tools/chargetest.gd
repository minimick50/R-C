extends Node
var main
var t := 0.0
var foes := []
func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://gale_isles_save.json"))
	main = load("res://main.tscn").instantiate()
	add_child(main)
	main.start_game()
func _process(d):
	t += d
	var p = main.player
	if t > 1.0 and not has_meta("a"):
		set_meta("a", 1)
		for e in get_tree().get_nodes_in_group("enemies"): e.queue_free()
		p.global_position = Vector3(-4, 2.2, 4)
		for a in [0.0, 2.1, 4.2]:
			foes.append(main.spawn_enemy(p.global_position + Vector3(cos(a) * 3.7, 0.3, sin(a) * 3.7), p.global_position, 0.5, Color(0.6, 0.35, 0.9)))
	if t > 1.3 and not has_meta("b"):
		set_meta("b", 1)
		for f in foes: f.hop_timer = 99.0
		Input.action_press("attack")
	if t > 2.6 and not has_meta("c"):
		set_meta("c", 1)
		print("charge=%.2f glowing=%s" % [p.charge, p.blade.material_override == p.glow_mat])
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("/tmp/claude-0/s/611976034616/scratchpad/shots/charge.png")
		Input.action_release("attack")
	if t > 2.75 and not has_meta("e"):
		set_meta("e", 1)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("/tmp/claude-0/s/611976034616/scratchpad/shots/charge_spin.png")
	if t > 3.2:
		var hp := []
		for f in foes: hp.append(f.health if is_instance_valid(f) else -1)
		print("foe hp after charged spin (start 3): ", hp, " glowing=", p.blade.material_override == p.glow_mat)
		get_tree().quit()
