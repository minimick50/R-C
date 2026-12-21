extends Node
var main
var t := 0.0
var wait := 0.0
var step := 0
var hp0 := 0
var shots := 0
var took_hit := false
const SHOTS := "/tmp/claude-0/s/611976034616/scratchpad/shots/"
func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://gale_isles_save.json"))
	main = load("res://main.tscn").instantiate()
	add_child(main)
	main.start_game()
	main._board_boat()
	main.boat.global_position = Vector3(40, 0, 30)
	main.tod = 0.97
func tap(a):
	Input.action_press(a)
	await get_tree().create_timer(0.05).timeout
	Input.action_release(a)
func _process(d):
	t += d
	wait -= d
	main.tod = 0.97
	if main.player.health < hp0:
		took_hit = true
	if wait > 0:
		return
	var ph = main.phantom
	match step:
		0:
			if is_instance_valid(ph):
				print("phantom spawned at ", ph.global_position, " boat ", main.boat.global_position)
				ph.global_position = main.boat.global_position + Vector3(0, 0, -45)
				hp0 = main.player.health
				step = 1
		1:
			if ph.engaged and t > 9.0:
				var dd: Vector3 = ph.global_position - main.cam_rig.global_position
				main.cam_rig.yaw = atan2(-dd.x, -dd.z)
				main.cam_rig.follow_heading = main.cam_rig.yaw
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(SHOTS + "phantom.png")
				print("engaged, boss bar=", main.hud.boss_name, " player took hit=", took_hit, " hp=", main.player.health)
				step = 2
		2:
			main.player.invuln = 5.0
			main.player.health = main.player.max_health
			main.boat.clear_damage()
			if not is_instance_valid(ph) or ph.dead:
				print("phantom sunk after %d shots, glass=%d, flag=%s, bar='%s'" % [shots, main.glass, main.phantom_sunk, main.hud.boss_name])
				step = 3
				wait = 1.0
				return
			# Line the boat up close and fire.
			main.boat.global_position = ph.global_position + Vector3(0, 0, 14)
			var lead: Vector3 = Vector3(-sin(ph.heading), 0, -cos(ph.heading)) * 9.0 * 0.45
			var dd: Vector3 = ph.global_position + lead - main.boat.cannon.global_position
			main.cam_rig.yaw = atan2(-dd.x, -dd.z)
			main.cam_rig.follow_heading = main.cam_rig.yaw
			main.cam_rig.auto_follow_heading = false
			if main.cannon_cooldown <= 0.0:
				main._fire_cannon()
				shots += 1
			wait = 0.3
		3:
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(SHOTS + "phantom_sunk.png")
			get_tree().quit()
	if t > 60:
		print("TIMEOUT step=", step)
		get_tree().quit()

