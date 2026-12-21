extends Node
## Puts main directly under the root (like the real game) to check the intro and low graphics.
var t := 0.0
var main
var step := 0
const SHOTS := "/tmp/claude-0/s/611976034616/scratchpad/shots/"
func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://gale_isles_save.json"))
	main = load("res://main.tscn").instantiate()
	get_tree().root.add_child.call_deferred(main)
func tap(a):
	Input.action_press(a)
	await get_tree().create_timer(0.05).timeout
	Input.action_release(a)
func _process(d):
	t += d
	if step == 0 and t > 0.5:
		main.start_game()
		step = 1
	elif step == 1 and t > 2.5:
		print("intro: state=", main.state, " page text=", main.hud.dialog_text.text.substr(0, 40))
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(SHOTS + "intro.png")
		step = 2
	elif step == 2 and t > 3.0:
		if main.state == "dialog":
			tap("interact")
			t = 2.8
		else:
			print("after intro: state=", main.state, " message=", main.hud.banner.text.substr(0, 30) if "banner" in main.hud else "")
			main.set_setting("low_gfx", 1.0)
			print("low gfx: shadows=", main.sun.shadow_enabled, " scale=", get_viewport().scaling_3d_scale)
			step = 3
	elif step == 3 and t > 4.5:
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(SHOTS + "lowgfx.png")
		get_tree().quit()
