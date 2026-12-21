extends Node
## Dev-only: loads the game, drives a few scenarios and saves screenshots.

var main: Node
var out := "/tmp/claude-0/s/611976034616/scratchpad/shots/"
var step := 0
var t := 0.0

func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(out)
	main = load("res://main.tscn").instantiate()
	add_child(main)

func _snap(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out + name + ".png")
	print("saved ", name, " player=", main.player.global_position, " hp=", main.player.health)

func _process(delta: float) -> void:
	t += delta
	match step:
		0:
			if t > 2.0: _snap("01_title"); step += 1
		1:
			if t > 2.5:
				main.start_game(); step += 1
		2:
			if t > 4.0: _snap("02_start"); step += 1
		3:
			Input.action_press("move_forward")
			if t > 5.5:
				Input.action_release("move_forward"); _snap("03_walk"); step += 1
		4:
			main.cam_rig.yaw = PI/2 + 0.4
			main.player.global_position = Vector3(25.5, 1.5, 0.5)
			if t > 6.5: _snap("04_dock"); step += 1
		5:
			main._board_boat(); step += 1
		6:
			Input.action_press("move_forward")
			if t > 10.0: _snap("05_sailing"); step += 1
		7:
			Input.action_release("move_forward")
			main._leave_boat()
			main.player.global_position = Vector3(105, 5, -42)
			main.cam_rig.yaw = 0.0
			main.cam_rig.snap()
			step += 1
		8:
			if t > 11.5: _snap("06_enemies"); step += 1
		9:
			Input.action_press("attack")
			if t > 11.6: Input.action_release("attack"); step += 1
		10:
			if t > 11.7: _snap("07_attack"); step += 1
		11:
			main.player.global_position = Vector3(25, 5, 128)
			main.cam_rig.yaw = PI
			main.cam_rig.snap(); step += 1
		12:
			if t > 13.5: _snap("08_ruins"); step += 1
		13:
			if t > 14.0: get_tree().quit()
