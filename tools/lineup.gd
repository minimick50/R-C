extends Node
## Dev-only: every townsfolk style and each enemy, lined up for a close look.
var main
var cam: Camera3D
const SHOTS := "/tmp/claude-0/s/611976034616/scratchpad/shots/"
func _ready():
	var tag: String = OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() > 0 else "x"
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://gale_isles_save.json"))
	main = load("res://main.tscn").instantiate()
	add_child(main)
	main.start_game()
	main.tod = 0.42
	await get_tree().create_timer(1.0).timeout
	main.hud.visible = false
	var base := Vector3(60, 0, 210)
	var floor_ := CSGBox3D.new()
	floor_.size = Vector3(30, 1, 10)
	floor_.position = base + Vector3(0, 9.5, 0)
	floor_.material = main.Toon.mat(Color(0.42, 0.58, 0.3), false)
	main.add_child(floor_)
	var y := 10.0
	var styles := ["captain", "wren", "scholar", "merchant", "brawler", "wright", "skipper"]
	for i in styles.size():
		var n = main.NpcScript.new()
		n.main = main
		n.style = styles[i]
		n.position = base + Vector3(-9 + i * 2.2, y, -1.5)
		main.add_child(n)
		n.set_process(false)
		n.set_physics_process(false)
	var foes := [main.PirateScript, main.MusketeerScript]
	for i in foes.size():
		var e = foes[i].new()
		e.main = main
		e.player = main.player
		e.position = base + Vector3(-4 + i * 3.0, y + 0.0, 2.0)
		e.home = e.position
		main.add_child(e)
		e.set_process(false)
		e.set_physics_process(false)
	main.player.global_position = base + Vector3(5, y + 0.6, 2.0)
	main.player.set_physics_process(false)
	cam = Camera3D.new()
	main.add_child(cam)
	cam.make_current()
	cam.global_position = base + Vector3(-1, y + 2.4, -10)
	cam.look_at(base + Vector3(-1, y + 1.0, 0))
	await get_tree().create_timer(0.8).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(SHOTS + "lineup_" + tag + ".png")
	get_tree().quit()
