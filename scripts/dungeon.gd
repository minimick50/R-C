extends Node3D
## Gale Cave: a small dungeon reached from Stone Isle.
## Built far outside the sea so nothing on the islands notices the player down here.
##
## Layout (local x/z, floor at y = 0):
##   A  entry hall   (0, 0)     14 x 14
##   B  bird hall    (0, -20)   16 x 16   west gate opens with two target eyes
##   C  key room     (-20, -20) 12 x 12   small key chest
##   D  queen's hall (0, -42)   20 x 20   locked door from B, the Gloop Queen

const Toon = preload("res://scripts/toon.gd")
const TargetScript = preload("res://scripts/target.gd")
const DivebirdScript = preload("res://scripts/divebird.gd")
const QueenScript = preload("res://scripts/queen.gd")

const ORIGIN := Vector3(700, 300, 700)
const H := 9.0
const FLOOR := Color(0.46, 0.42, 0.4)
const WALL := Color(0.52, 0.5, 0.55)
const TRIM := Color(0.35, 0.5, 0.55)

var main: Node
var body: StaticBody3D
var gate: Node3D
var door: Node3D
var shutter: Node3D
var queen: Node
var fight := "idle"   # idle, on, done
var gate_lit := 0
var flames: Array = []


func _ready() -> void:
	position = ORIGIN
	body = StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	add_child(body)
	_room(Vector2(0, 0), Vector2(14, 14), {"n": 4.0})
	_corridor(Vector2(0, -7), Vector2(0, -12), 4.0)
	_room(Vector2(0, -20), Vector2(16, 16), {"s": 4.0, "w": 4.0, "n": 4.0})
	_corridor(Vector2(-8, -20), Vector2(-14, -20), 4.0)
	_room(Vector2(-20, -20), Vector2(12, 12), {"e": 4.0})
	_corridor(Vector2(0, -28), Vector2(0, -32), 4.0)
	_room(Vector2(0, -42), Vector2(20, 20), {"s": 4.0})

	for p in [Vector3(-6.4, 3, 4), Vector3(6.4, 3, 4), Vector3(-7.4, 3, -16), Vector3(7.4, 3, -24), Vector3(-25.4, 3, -20),
			Vector3(-9.4, 3, -36), Vector3(9.4, 3, -36), Vector3(-9.4, 3, -48), Vector3(9.4, 3, -48)]:
		_torch(p)
	# Exit glyph in the entry hall.
	_glyph(Vector3(0, 0.05, 4.5))
	main.add_interactable(to_global(Vector3(0, 0.5, 4.5)), 2.0, "E  Leave the cave", main.exit_cave)
	main._sign(body, Vector3(3.5, 0, 5.5), "\"Gale Cave\"\nThe windsmith's old workshop. Its doors answer to keys and to thrown things.\nBeware the Queen who rules the deepest hall.")

	_spawn_enemies()
	_build_gate()
	_build_door()
	_build_boss_room()


func _box(size: Vector3, pos: Vector3, color: Color, outline := false) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = Toon.box(size)
	mi.material_override = Toon.mat(color, outline)
	mi.position = pos
	body.add_child(mi)
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	cs.shape = sh
	cs.position = pos
	body.add_child(cs)


func _wall_x(z: float, x0: float, x1: float, gap: float) -> void:
	# A wall running along x at depth z, with an optional centred doorway.
	var cx := (x0 + x1) * 0.5
	if gap <= 0.0:
		_box(Vector3(x1 - x0 + 1, H, 1), Vector3(cx, H * 0.5, z), WALL)
		return
	var lw := (x1 - x0 - gap) * 0.5
	_box(Vector3(lw + 0.5, H, 1), Vector3(x0 + lw * 0.5 - 0.25, H * 0.5, z), WALL)
	_box(Vector3(lw + 0.5, H, 1), Vector3(x1 - lw * 0.5 + 0.25, H * 0.5, z), WALL)
	_box(Vector3(gap, H - 4.0, 1), Vector3(cx, 4.0 + (H - 4.0) * 0.5, z), WALL)
	_box(Vector3(gap + 0.6, 0.4, 1.2), Vector3(cx, 4.0, z), TRIM, true)


func _wall_z(x: float, z0: float, z1: float, gap: float) -> void:
	var cz := (z0 + z1) * 0.5
	if gap <= 0.0:
		_box(Vector3(1, H, z1 - z0 + 1), Vector3(x, H * 0.5, cz), WALL)
		return
	var lw := (z1 - z0 - gap) * 0.5
	_box(Vector3(1, H, lw + 0.5), Vector3(x, H * 0.5, z0 + lw * 0.5 - 0.25), WALL)
	_box(Vector3(1, H, lw + 0.5), Vector3(x, H * 0.5, z1 - lw * 0.5 + 0.25), WALL)
	_box(Vector3(1, H - 4.0, gap), Vector3(x, 4.0 + (H - 4.0) * 0.5, cz), WALL)
	_box(Vector3(1.2, 0.4, gap + 0.6), Vector3(x, 4.0, cz), TRIM, true)


func _room(c: Vector2, size: Vector2, gaps: Dictionary) -> void:
	var x0 := c.x - size.x * 0.5
	var x1 := c.x + size.x * 0.5
	var z0 := c.y - size.y * 0.5
	var z1 := c.y + size.y * 0.5
	_box(Vector3(size.x + 1, 1, size.y + 1), Vector3(c.x, -0.5, c.y), FLOOR)
	_box(Vector3(size.x + 1, 1, size.y + 1), Vector3(c.x, H + 0.5, c.y), WALL.darkened(0.3))
	_wall_x(z0, x0, x1, gaps.get("n", 0.0))
	_wall_x(z1, x0, x1, gaps.get("s", 0.0))
	_wall_z(x0, z0, z1, gaps.get("w", 0.0))
	_wall_z(x1, z0, z1, gaps.get("e", 0.0))
	# Floor tiles pattern for a bit of texture.
	for i in int(size.x / 4.0):
		for k in int(size.y / 4.0):
			if (i + k) % 2 == 0:
				var mi := MeshInstance3D.new()
				mi.mesh = Toon.box(Vector3(3.8, 0.04, 3.8))
				mi.material_override = Toon.mat(FLOOR.lightened(0.08), false)
				mi.position = Vector3(x0 + 2.0 + i * 4.0, 0.02, z0 + 2.0 + k * 4.0)
				body.add_child(mi)


func _corridor(a: Vector2, b: Vector2, w: float) -> void:
	var c := (a + b) * 0.5
	if absf(a.x - b.x) < 0.01:
		var len := absf(a.y - b.y)
		_box(Vector3(w + 1, 1, len), Vector3(c.x, -0.5, c.y), FLOOR)
		_box(Vector3(w + 2, 1, len), Vector3(c.x, 4.5, c.y), WALL.darkened(0.3))
		_box(Vector3(1, 4.0, len), Vector3(c.x - w * 0.5 - 0.5, 2.0, c.y), WALL)
		_box(Vector3(1, 4.0, len), Vector3(c.x + w * 0.5 + 0.5, 2.0, c.y), WALL)
	else:
		var len := absf(a.x - b.x)
		_box(Vector3(len, 1, w + 1), Vector3(c.x, -0.5, c.y), FLOOR)
		_box(Vector3(len, 1, w + 2), Vector3(c.x, 4.5, c.y), WALL.darkened(0.3))
		_box(Vector3(len, 4.0, 1), Vector3(c.x, 2.0, c.y - w * 0.5 - 0.5), WALL)
		_box(Vector3(len, 4.0, 1), Vector3(c.x, 2.0, c.y + w * 0.5 + 0.5), WALL)


func _torch(p: Vector3) -> void:
	var holder := Node3D.new()
	holder.position = p
	add_child(holder)
	Toon.add(holder, Toon.cyl(0.12, 0.08, 0.7, 6), Color(0.35, 0.22, 0.12), Vector3(0, -0.2, 0))
	Toon.add(holder, Toon.cyl(0.2, 0.14, 0.2, 8), Color(0.3, 0.3, 0.32), Vector3(0, 0.2, 0))
	var flame := MeshInstance3D.new()
	flame.mesh = Toon.sphere(0.2, 8, 4)
	flame.material_override = Toon.unshaded(Color(1.0, 0.7, 0.25))
	flame.position = Vector3(0, 0.45, 0)
	flame.scale = Vector3(1, 1.6, 1)
	holder.add_child(flame)
	flames.append(flame)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.8, 0.6)
	l.light_energy = 1.0
	l.omni_range = 13.0
	l.position = Vector3(0, 0.6, 0)
	holder.add_child(l)


func _glyph(p: Vector3) -> void:
	var ring := TorusMesh.new()
	ring.inner_radius = 0.9
	ring.outer_radius = 1.2
	var mi := Toon.add(self, ring, Color(0.6, 0.95, 1.0), p, Vector3.ZERO, Vector3(1, 0.15, 1), false)
	mi.material_override = Toon.unshaded(Color(0.6, 0.95, 1.0))


func _spawn_enemies() -> void:
	var a := to_global(Vector3(0, 0, -2))
	main.spawn_enemy(a + Vector3(-3, 1, -2), a, 5.0, Color(0.45, 0.55, 0.95))
	main.spawn_enemy(a + Vector3(3, 1, -1), a, 5.0, Color(0.45, 0.55, 0.95))
	var b := to_global(Vector3(0, 0, -20))
	main.spawn_enemy(b + Vector3(-3, 1, 2), b, 6.0, Color(0.45, 0.55, 0.95))
	main.spawn_enemy(b + Vector3(3, 1, -2), b, 6.0, Color(0.45, 0.55, 0.95), 1.4)
	for i in 2:
		var bird := DivebirdScript.new()
		bird.main = main
		bird.home = b
		bird.home_radius = 6.5
		bird.ground_y = b.y
		bird.circle_r = 4.0 + i
		main.add_child.call_deferred(bird)
	var c := to_global(Vector3(-20, 0, -20))
	main.spawn_crab(c + Vector3(2, 1, 2), c, 4.0)


func _build_gate() -> void:
	main._chest(to_global(Vector3(-22, 0, -20)), "cave_key", "small_key", 0)
	if main.opened_chests.has("cave_key"):
		return
	gate = StaticBody3D.new()
	gate.collision_layer = 1
	gate.position = Vector3(-8, 0, -20)
	add_child(gate)
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(0.6, 4.0, 4.2)
	cs.shape = sh
	cs.position.y = 2.0
	gate.add_child(cs)
	for k in 6:
		Toon.add(gate, Toon.cyl(0.09, 0.09, 4.0, 6), Color(0.3, 0.3, 0.34), Vector3(0, 2.0, -1.75 + k * 0.7))
	Toon.add(gate, Toon.box(Vector3(0.3, 0.25, 4.2)), Color(0.3, 0.3, 0.34), Vector3(0, 3.6, 0))
	for tp in [Vector3(-6.0, 7.0, -14.0), Vector3(6.0, 7.0, -26.0)]:
		var tg := TargetScript.new()
		tg.main = main
		tg.pole_h = 2.0
		tg.position = to_global(tp)
		tg.on_lit = func():
			gate_lit += 1
			if gate_lit >= 2:
				main.play_sfx("pearl")
				main.hud.show_message("The west gate rises!", 2.5)
				var tw := gate.create_tween()
				tw.tween_property(gate, "position:y", 4.5, 1.0)
				tw.tween_callback(gate.queue_free)
			else:
				main.hud.show_message("One eye shuts. One more!", 2.0)
		main.add_child(tg)


func _build_door() -> void:
	if main.cave_door_open:
		return
	door = StaticBody3D.new()
	door.collision_layer = 1
	door.position = Vector3(0, 0, -28)
	add_child(door)
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(4.2, 4.0, 0.6)
	cs.shape = sh
	cs.position.y = 2.0
	door.add_child(cs)
	Toon.add(door, Toon.box(Vector3(4.0, 4.0, 0.4)), Color(0.5, 0.32, 0.16), Vector3(0, 2.0, 0))
	for y in [0.8, 3.2]:
		Toon.add(door, Toon.box(Vector3(4.1, 0.25, 0.5)), Color(0.3, 0.3, 0.34), Vector3(0, y, 0))
	Toon.add(door, Toon.cyl(0.35, 0.35, 0.3, 10), Color(1.0, 0.8, 0.3), Vector3(0, 2.0, 0.3), Vector3(90, 0, 0))
	Toon.add(door, Toon.box(Vector3(0.12, 0.3, 0.1)), Color(0.15, 0.1, 0.05), Vector3(0, 1.95, 0.46))
	var p := to_global(Vector3(0, 0.5, -26.5))
	main.add_interactable(p, 2.6, "E  Unlock the door", _unlock, func(): return is_instance_valid(door) and not door.is_queued_for_deletion() and main.has_small_key)
	main.add_interactable(p, 2.6, "Locked. A Small Key opens this door.", func(): main.play_sfx("tick"), func(): return is_instance_valid(door) and not main.has_small_key)


func _unlock() -> void:
	main.has_small_key = false
	main.cave_door_open = true
	main.play_sfx("chime")
	main.hud.show_message("Unlocked!", 2.0)
	main.save_game()
	var tw := door.create_tween()
	tw.tween_property(door, "position:y", -4.2, 1.2)
	tw.tween_callback(door.queue_free)


func _build_boss_room() -> void:
	# Pillars for a bit of cover.
	for p in [Vector3(-5, 0, -38), Vector3(5, 0, -38), Vector3(-5, 0, -46), Vector3(5, 0, -46)]:
		_box(Vector3(1.4, H, 1.4), Vector3(p.x, H * 0.5, p.z), WALL.lightened(0.05), true)
	if main.cave_cleared:
		_spawn_prize()
		return
	fight = "idle"


func _process(delta: float) -> void:
	var t := Time.get_ticks_msec() * 0.001
	for i in flames.size():
		flames[i].scale = Vector3(1, 1.5 + sin(t * 11.0 + i * 1.7) * 0.2, 1)
	if fight == "idle" and main.in_cave and main.state == "play":
		var lp := to_local(main.player.global_position)
		if lp.z < -34.0 and lp.y > -2.0:
			_start_fight()
	elif fight == "on":
		var d := to_global(Vector3(0, 0, -42))
		var alive := false
		for e in get_tree().get_nodes_in_group("enemies"):
			var off: Vector3 = e.global_position - d
			if absf(off.x) < 11.0 and absf(off.z) < 11.0 and absf(off.y) < 6.0:
				alive = true
				break
		if not alive and not is_instance_valid(queen):
			_win()


func _start_fight() -> void:
	fight = "on"
	shutter = StaticBody3D.new()
	shutter.collision_layer = 1
	shutter.position = Vector3(0, 4.5, -32)
	add_child(shutter)
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(4.2, 4.0, 0.6)
	cs.shape = sh
	cs.position.y = 2.0
	shutter.add_child(cs)
	for k in 6:
		Toon.add(shutter, Toon.cyl(0.09, 0.09, 4.0, 6), Color(0.3, 0.3, 0.34), Vector3(-1.75 + k * 0.7, 2.0, 0))
	var tw := shutter.create_tween()
	tw.tween_property(shutter, "position:y", 0.0, 0.4)
	main.play_sfx("boom")
	main.shake_camera(0.4)
	var centre := to_global(Vector3(0, 0, -44))
	var q := QueenScript.new()
	q.main = main
	q.player = main.player
	q.home = centre
	q.home_radius = 8.5
	q.size = 2.6
	q.color = Color(0.95, 0.4, 0.7)
	q.damage = 2
	q.position = centre + Vector3(0, 6, 0)
	main.add_child(q)
	queen = q
	main.hud.show_message("The Bogtoad Mother!", 2.5)


func _win() -> void:
	fight = "done"
	main.cave_cleared = true
	main.play_sfx("pearl")
	main.hud.show_message("Gale Cave is cleared!\nA treasure chest appears.", 3.5)
	if is_instance_valid(shutter):
		var tw := shutter.create_tween()
		tw.tween_property(shutter, "position:y", 4.5, 0.8)
		tw.tween_callback(shutter.queue_free)
	_spawn_prize()
	main.save_game()


func _spawn_prize() -> void:
	main._chest(to_global(Vector3(0, 0, -47)), "cave_prize", "heart_container", 0)
	_glyph(Vector3(0, 0.05, -40))
	main.add_interactable(to_global(Vector3(0, 0.5, -40)), 2.0, "E  Leave the cave", main.exit_cave)
