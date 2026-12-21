extends Node
var main
var t := 0.0
var step := 0
var press_t := -1.0
var catches := 0
var shot1 := false
var shot2 := false
const SHOTS := "/tmp/claude-0/s/611976034616/scratchpad/shots/"
func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://gale_isles_save.json"))
	main = load("res://main.tscn").instantiate()
	add_child(main)
	main.start_game()
	main.player.global_position = Vector3(23.5, 1.3, -0.6)
	main.cam_rig.yaw = PI * 0.25
func _press(a):
	Input.action_press(a)
	press_t = t
func _process(d):
	t += d
	if press_t >= 0.0 and t - press_t > 0.05:
		for a in ["interact", "jump"]:
			Input.action_release(a)
		press_t = -1.0
	var f = main.fishing
	if step == 0 and t > 1.0:
		print("prompt at dock: ", main.hud.prompt_label.text)
		_press("interact")
		step = 1
	elif step == 1:
		if f.phase == "wait":
			if not shot1 and t > 3.0:
				shot1 = true
				get_viewport().get_texture().get_image().save_png(SHOTS + "fish_wait.png")
			f.timer = minf(f.timer, 0.3)
		elif f.phase == "bite" and press_t < 0.0:
			print("bite prompt: ", main.hud.prompt_label.text)
			_press("interact")
		elif f.phase == "reel" and not shot2 and f.fish_t > 0.4:
			shot2 = true
			get_viewport().get_texture().get_image().save_png(SHOTS + "fish_reel.png")
		if main.fish_log.values().reduce(func(a, b): return a + b, 0) >= 5:
			step = 2
			print("log=", main.fish_log, " glass=", main.glass, " state=", main.state)
	elif step == 2 and f.phase == "wait":
		_press("jump")
		step = 3
	elif step == 3 and t > 0.5 + press_t and press_t < 0.0:
		print("after stop: state=", main.state, " controls=", main.player.controls_enabled, " fishing visible=", f.visible)
		var s = FileAccess.get_file_as_string("user://gale_isles_save.json")
		print("saved fish_log: ", JSON.parse_string(s).get("fish_log"))
		get_tree().quit()
	if t > 40:
		print("TIMEOUT step=", step, " phase=", f.phase)
		get_tree().quit()
