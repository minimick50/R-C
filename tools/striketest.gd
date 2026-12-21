extends Node
var main
var boss
var t := 0.0
var shot := false
var hp0 := 0
const BS = preload("res://scripts/boss.gd")
const SHOTS := "/tmp/claude-0/s/611976034616/scratchpad/shots/"
func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://gale_isles_save.json"))
	main = load("res://main.tscn").instantiate()
	add_child(main)
	main.start_game()
	main._spawn_storm_isle()
func _process(d):
	t += d
	if boss == null:
		for n in main.get_children():
			if n.get_script() == BS: boss = n
		if boss:
			main.player.global_position = main.STORM_CENTER + Vector3(6, 2.5, 6)
			main.player.max_health = 20
			main.player.health = 20
			hp0 = 20
			boss.health = boss.max_hp / 2
			boss.summoned = 2
		return
	boss.leap_timer = 99.0
	boss.hop_timer = 99.0
	if not shot and boss.strikes.size() > 0 and boss.strikes[0].t < 0.5:
		shot = true
		var dd: Vector3 = boss.global_position - main.player.global_position
		main.cam_rig.yaw = atan2(-dd.x, -dd.z)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(SHOTS + "strike_warn.png")
	if t > 9.0:
		print("phase2=%s player hp %d -> %d (standing still)" % [boss.phase2, hp0, main.player.health])
		get_tree().quit()
