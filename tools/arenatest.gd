extends Node
# Drives a full Brawler's Ring run: the test fights with god-mode on and
# auto-targets the nearest foe so we check the wave logic, not aim.
var main
var t := 0.0
var step := 0
var last_wave := 0
const SHOTS := "/tmp/claude-0/s/611976034616/scratchpad/shots/"
const C := Vector3(170, 0, 150)
func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://gale_isles_save.json"))
	main = load("res://main.tscn").instantiate()
	add_child(main)
	main.start_game()
func tap(a):
	Input.action_press(a)
	await get_tree().create_timer(0.05).timeout
	Input.action_release(a)
func _process(d):
	t += d
	var p = main.player
	match step:
		0:
			if t > 1.0:
				p.global_position = C + Vector3(0, 2.3, 10.5)
				main.cam_rig.yaw = 0.0
				main.cam_rig.snap()
				step = 1
				t = 0
		1:
			if t > 0.8:
				await RenderingServer.frame_post_draw
				if step != 1: return
				get_viewport().get_texture().get_image().save_png(SHOTS + "arena.png")
				print("prompt: ", main.hud.prompt_label.text if "prompt_label" in main.hud else "?")
				main.arena.talk()
				for i in 6: main.hud.dialog_input(true, 0)
				print("active=", main.arena.active)
				p.global_position = C + Vector3(0, 2.3, 0)
				step = 2
				t = 0
		2:
			p.health = p.max_health
			p.invuln = 0.5
			if main.arena.wave != last_wave:
				last_wave = main.arena.wave
				print("wave %d foes=%d at t=%.1f" % [last_wave, main.arena.foes.size(), t])
				if last_wave == 3:
					await get_tree().create_timer(0.8).timeout
					await RenderingServer.frame_post_draw
					get_viewport().get_texture().get_image().save_png(SHOTS + "arena_wave.png")
			# Hit the nearest foe with the sword's damage (directly, like a perfect player).
			for f in main.arena.foes:
				if is_instance_valid(f) and not f.dead and fmod(t, 0.5) < d:
					if f.has_method("_stun") and f.mode != "stunned": f._stun(2.0)
					if "hurt_timer" in f: f.hurt_timer = 0.0
					if "hurt" in f: f.hurt = 0.0
					f.hit(f.face if f.get_script() == main.MossguardScript else Vector3.FORWARD, 2)
			if not main.arena.active:
				print("arena over at t=%.1f: won=%s sword=%d blade_level=%d" % [t, main.arena_won, main.sword_level, p.sword_level])
				for i in 4: main.hud.dialog_input(true, 0)
				step = 3
				t = 0
			elif t > 90:
				print("TIMEOUT wave=", main.arena.wave); get_tree().quit()
		3:
			if t > 0.5:
				await RenderingServer.frame_post_draw
				if step != 3: return
				get_viewport().get_texture().get_image().save_png(SHOTS + "arena_blade.png")
				var s = JSON.parse_string(FileAccess.get_file_as_string("user://gale_isles_save.json"))
				print("saved arena_won=%s sword_level=%s" % [s.arena_won, s.sword_level])
				# Leaving the ring fails a new run.
				main.arena.start()
				p.global_position = C + Vector3(0, 2.3, 16)
				step = 4
				t = 0
		4:
			if t > 2.5:
				print("after leaving: active=%s foes=%d" % [main.arena.active, main.arena.foes.size()])
				get_tree().quit()
