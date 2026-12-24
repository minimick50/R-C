extends RefCounted
## Loads every save in the folder CC_SAVES that belongs to the level CC_WORLD, the way Continue on the title screen does, and looks
## the level over each time: is Jax where he was and on his feet, is the quest where it was, is there an arrow, and is everybody it
## concerns to be seen? The saves are made by audit.gd while a playthrough runs. One line per fault, starting AUDIT|.
## CC_PART "2/3" does the second third of them.

func run(L) -> void:
	var dir := OS.get_environment("CC_SAVES")
	var part := OS.get_environment("CC_PART").split("/") if OS.has_environment("CC_PART") else PackedStringArray(["1", "1"])
	var all := []
	for f in DirAccess.get_files_at(dir):
		if OS.get_environment("CC_WORLD") in ["", f.get_slice("__", 0)]:
			all.append(f)
	all.sort()
	var n := 0
	for i in all.size():
		if i % int(part[1]) != int(part[0]) - 1:
			continue
		n += 1
		await _one(L, dir, all[i])
	print("AUDITED %d saves" % n)

func _one(L, dir: String, file: String) -> void:
	var tag := file.get_basename()
	Game.new_game()
	var f := FileAccess.open(Game.SAVE_PATH, FileAccess.WRITE)
	f.store_string(FileAccess.get_file_as_string(dir.path_join(file)))
	f.close()
	if not Game.load_game():
		print("AUDIT|%s|save|will not load" % tag)
		return
	Game.in_menu = false
	var was := Game.quests.duplicate(true)
	var at := Game.player_position
	var id := file.get_slice("__", 0)
	L.get_tree().change_scene_to_file("res://scenes/%s.tscn" % id)
	await L.get_tree().process_frame
	await L.get_tree().process_frame
	var w: Node = L.get_tree().current_scene
	L.w = w
	L.t.w = w
	for k in 100:
		await L.get_tree().physics_frame
	if w.dialogue.active:
		var said: String = str(w.dialogue._lines[0]).left(70)
		await L.skip()
		print("SAVE %s opens with a talk: %s" % [tag, said])
	var p: Player = w.player
	var gone := Vector2(p.global_position.x - at.x, p.global_position.z - at.z).length()
	if gone > 3.0 or absf(p.global_position.y - at.y) > 4.0:
		print("AUDIT|%s|jax|saved at %s, came back at %s" % [tag, at.snapped(Vector3.ONE * 0.1), p.global_position.snapped(Vector3.ONE * 0.1)])
	if not p.is_on_floor() and gone < 3.0:
		for k in 90:
			await L.get_tree().physics_frame
		if not p.is_on_floor():
			print("AUDIT|%s|jax|not on his feet at %s" % [tag, p.global_position.snapped(Vector3.ONE * 0.1)])
	for k in 240:
		if p.controls_enabled:
			break
		await L.get_tree().physics_frame
	if not p.controls_enabled:
		print("AUDIT|%s|jax|cannot move" % tag)
	for q in was:
		if Game.quests.get(q, {}) != was[q]:
			print("AUDIT|%s|quest|%s was %s, now %s" % [tag, q, was[q], Game.quests.get(q)])
	var eyes: Node = load("res://tools/dev/audit.gd").new()
	L.add_child(eyes)
	eyes.set_physics_process(false)
	eyes._scene = w
	eyes._look_round()
	var q: String = file.get_slice("__", 1)
	if Game.is_quest_active(q) and not Game.elsewhere(q):
		var m := Game.objective_marker(q)
		var node: Variant = Game.markers.get(m)
		if not is_instance_valid(node):
			print("AUDIT|%s|arrow|none: '%s' wants %s" % [tag, Game.objective_text(q), m])
		elif not (node as Node3D).is_visible_in_tree():
			print("AUDIT|%s|arrow|points at something unseen: %s" % [tag, m])
	for c in L.get_tree().get_nodes_in_group("npc"):
		if c.is_visible_in_tree() and not c.has_meta("stays"):
			eyes._person(c)
	eyes.queue_free()
	print("SAVE %s ok" % tag)
