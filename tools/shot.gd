extends Node
## Dev-only: drives scripted scenarios and saves screenshots.

var main: Node
var out := "/tmp/claude-0/s/611976034616/scratchpad/shots/"
var t := 0.0
var steps: Array = []
var idx := 0
var wait := 0.0

func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(out)
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://gale_isles_save.json"))
	main = load("res://main.tscn").instantiate()
	add_child(main)
	steps = [
		[2.0, func(): snap("01_title")],
		[0.2, func(): main.start_game()],
		[1.5, func(): snap("02_start")],
		[0.1, func():
			main.player.global_position = Vector3(11, 2.2, 0.5)
			main.cam_rig.yaw = -0.6
			main.cam_rig.snap()
			main._talk_captain()],
		[1.5, func(): snap("03_dialog")],
		[0.1, func():
			for i in 12: main.hud.dialog_input(true, 0)],
		[0.3, func(): main._talk_shop()],
		[1.5, func(): main.hud.dialog_input(false, 1)],
		[0.3, func(): snap("04_shop")],
		[0.1, func():
			main.hud.dialog_input(false, 1)
			main.hud.dialog_input(true, 0)
			main.hud.dialog_input(true, 0)],
		[0.3, func():
			main.player.global_position = Vector3(3.2, 2.2, -1.0)
			main.player.facing = Vector3(0, 0, -1)
			main.cam_rig.yaw = 0.3
			main.cam_rig.snap()],
		[0.8, func(): main.player._attack()],
		[0.15, func(): snap("05_barrel")],
		[0.1, func():
			main._board_boat()
			main.boat.speed = 15.0
			Input.action_press("move_forward")],
		[3.0, func(): snap("06_sail")],
		[0.1, func():
			Input.action_release("move_forward")
			main._leave_boat()
			main.pearls = 3
			main._spawn_storm_isle()
			main.player.global_position = main.STORM_CENTER + Vector3(0, 3, 9)
			main.cam_rig.yaw = 0.0
			main.cam_rig.snap()],
		[2.5, func(): snap("07_boss")],
		[2.5, func(): snap("08_boss2")],
		[0.1, func(): main.player.global_position = Vector3(-45, 3, 63.5); main.cam_rig.yaw = PI; main.cam_rig.snap()],
		[1.5, func(): snap("09_chest")],
		[0.5, func(): get_tree().quit()],
	]

func snap(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out + name + ".png")
	print("saved ", name, " player=", main.player.global_position, " hp=", main.player.health, " glass=", main.glass)

func _process(delta: float) -> void:
	if idx >= steps.size():
		return
	wait += delta
	if wait >= steps[idx][0]:
		wait = 0.0
		steps[idx][1].call()
		idx += 1
