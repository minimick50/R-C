extends "res://scripts/dungeon.gd"
## Tidewell Vault: the second dungeon, under Ruin Isle. Its hatch is sealed by
## cracked stone, so the Bomb Bag is needed to get in.
##
## Layout (local x/z, floor at y = 0):
##   A  entry hall   (0, 0)      14 x 14   bomb pickups
##   B  guard hall   (0, -20)    18 x 16   cracked wall to the north (bomb it)
##   C  pit hall     (0, -44)    20 x 24   pit in the middle; boomerang the eye to lower the bridge
##   D  key room     (-22, -52)  12 x 12   off the far side of the pit
##   E  Ironshell's den (0, -74) 24 x 24   behind the locked door

const CrackRockScript = preload("res://scripts/crackrock.gd")
const ShellbackScript = preload("res://scripts/shellback.gd")

const V_ORIGIN := Vector3(700, 300, 1000)
const V_FLOOR := Color(0.36, 0.48, 0.5)
const V_WALL := Color(0.42, 0.56, 0.6)
const V_TRIM := Color(0.95, 0.6, 0.45)
const BOSS_HP := 14

var bridge: Node3D
var boss: Node3D
var vdoor: Node3D
var bomb_timer := 6.0
var adds_spawned := false
var water_mat: StandardMaterial3D


func _ready() -> void:
	position = V_ORIGIN
	body = StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	add_child(body)
	_room(Vector2(0, 0), Vector2(14, 14), {"n": 4.0})
	_corridor(Vector2(0, -7), Vector2(0, -12), 4.0)
	_room(Vector2(0, -20), Vector2(18, 16), {"s": 4.0, "n": 4.0})
	_corridor(Vector2(0, -28), Vector2(0, -32), 4.0)
	_pit_hall()
	_corridor(Vector2(-10, -52), Vector2(-16, -52), 4.0)
	_room(Vector2(-22, -52), Vector2(12, 12), {"e": 4.0})
	_corridor(Vector2(0, -56), Vector2(0, -62), 4.0)
	_room(Vector2(0, -74), Vector2(24, 24), {"s": 4.0})

	for p in [Vector3(-6.4, 3, 4), Vector3(6.4, 3, 4), Vector3(-8.4, 3, -16), Vector3(8.4, 3, -24),
			Vector3(-9.4, 3, -36), Vector3(9.4, 3, -36), Vector3(9.4, 3, -52), Vector3(-27.4, 3, -52),
			Vector3(-11.4, 3, -66), Vector3(11.4, 3, -66), Vector3(-11.4, 3, -82), Vector3(11.4, 3, -82)]:
		_torch(p)
	_glyph(Vector3(0, 0.05, 4.5))
	main.add_interactable(to_global(Vector3(0, 0.5, 4.5)), 2.0, "E  Leave the vault", main.exit_vault)
	main._sign(body, Vector3(3.5, 0, 5.5), "\"Tidewell Vault\"\nWhere the windsmiths kept their blasting powder.\nCracked stone gives way to bombs. The Ironshell guards the deepest den.")
	for p in [Vector3(-4, 0.6, -3), Vector3(4, 0.6, -3)]:
		main.spawn_pickup("bomb", 3, to_global(p))

	var b := to_global(Vector3(0, 0, -20))
	main.spawn_enemy(b + Vector3(-4, 1, 2), b, 7.0, Color(0.95, 0.5, 0.4))
	main.spawn_enemy(b + Vector3(4, 1, -1), b, 7.0, Color(0.95, 0.5, 0.4))
	main.spawn_shellback(b + Vector3(0, 1, -4), b, 7.0)
	if not main.vault_wall_open:
		var cr := CrackRockScript.new()
		cr.main = main
		cr.radius = 2.4
		cr.position = to_global(Vector3(0, 0, -28.6))
		cr.on_blast = func():
			main.vault_wall_open = true
			main.hud.show_message("The cracked wall crumbles!", 2.5)
			main.save_game()
		main.add_child.call_deferred(cr)
	var d := to_global(Vector3(-22, 0, -52))
	main.spawn_crab(d + Vector3(2, 1, 2), d, 4.0)
	main.spawn_crab(d + Vector3(-2, 1, -2), d, 4.0)
	main._chest(to_global(Vector3(-25, 0, -52)), "vault_key", "vault_key", 0)

	_build_bridge()
	_build_vdoor()
	for p in [Vector3(-6, 0, -68), Vector3(6, 0, -68), Vector3(-6, 0, -80), Vector3(6, 0, -80)]:
		_box(Vector3(1.6, H, 1.6), Vector3(p.x, H * 0.5, p.z), V_WALL.lightened(0.08), true)
	if main.vault_cleared:
		_spawn_vault_prize()
	fight = "idle"


func _box(size: Vector3, pos: Vector3, color: Color, outline := false) -> void:
	var c := color
	if color == FLOOR:
		c = V_FLOOR
	elif color == WALL:
		c = V_WALL
	elif color == WALL.darkened(0.3):
		c = V_WALL.darkened(0.35)
	elif color == TRIM:
		c = V_TRIM
	super._box(size, pos, c, outline)


func _pit_hall() -> void:
	# Like _room, but the floor has a wide pit across the middle (z -40 .. -48).
	var x0 := -10.0
	var x1 := 10.0
	var z0 := -56.0
	var z1 := -32.0
	_box(Vector3(21, 1, 9), Vector3(0, -0.5, -36), FLOOR)
	_box(Vector3(21, 1, 9), Vector3(0, -0.5, -52), FLOOR)
	_box(Vector3(21, 1, 25), Vector3(0, H + 0.5, -44), WALL.darkened(0.3))
	_wall_x(z0, x0, x1, 4.0)
	_wall_x(z1, x0, x1, 4.0)
	_wall_z(x1, z0, z1, 0.0)
	# West wall of the pit hall has a doorway to the key room at z = -52.
	_wall_z(x0, -56.0, -48.0, 4.0)
	_box(Vector3(1, H, 16), Vector3(x0, H * 0.5, -40), WALL)
	# The pit: deep walls and dark water far below.
	_box(Vector3(21, 1, 9), Vector3(0, -12.5, -44), FLOOR.darkened(0.4))
	var water := MeshInstance3D.new()
	water.mesh = Toon.box(Vector3(20, 0.1, 8))
	water_mat = Toon.unshaded(Color(0.15, 0.4, 0.6))
	water.material_override = water_mat
	water.position = Vector3(0, -9.0, -44)
	add_child(water)
	for x in [x0, x1]:
		_box(Vector3(1, 12, 9), Vector3(x, -6.0, -44), WALL.darkened(0.3))
	for z in [-40.2, -47.8]:
		_box(Vector3(20, 12, 0.6), Vector3(0, -6.5, z), WALL.darkened(0.3))
	# Edge trim so the drop reads clearly.
	for z in [-40.3, -47.7]:
		var mi := MeshInstance3D.new()
		mi.mesh = Toon.box(Vector3(20, 0.08, 0.4))
		mi.material_override = Toon.mat(V_TRIM, false)
		mi.position = Vector3(0, 0.04, z)
		body.add_child(mi)
	main._sign(body, Vector3(4.5, 0, -34.5), "The bridge lies folded below.\nStrike the eye on the far wall and it will rise.\nToo far for a sword. Something thrown, perhaps?")


func _build_bridge() -> void:
	bridge = StaticBody3D.new()
	bridge.collision_layer = 1
	bridge.position = Vector3(0, 0, -44)
	add_child(bridge)
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(3.6, 1.0, 8.4)
	cs.shape = sh
	cs.position.y = -0.5
	bridge.add_child(cs)
	Toon.add(bridge, Toon.box(Vector3(3.6, 0.5, 8.4)), Color(0.55, 0.38, 0.22), Vector3(0, -0.25, 0))
	for k in 7:
		Toon.add(bridge, Toon.box(Vector3(3.7, 0.08, 0.15)), Color(0.35, 0.22, 0.12), Vector3(0, 0.02, -3.6 + k * 1.2), Vector3.ZERO, Vector3.ONE, false)
	if main.vault_bridge:
		return
	bridge.position.y = -11.0
	var tg := TargetScript.new()
	tg.main = main
	tg.pole_h = 0.3
	tg.position = to_global(Vector3(-4.0, 3.0, -55.2))
	tg.on_lit = func():
		main.vault_bridge = true
		main.hud.show_message("The bridge rises from the depths!", 2.5)
		main.play_sfx("pearl")
		var tw := bridge.create_tween()
		tw.tween_property(bridge, "position:y", 0.0, 1.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		main.save_game()
	main.add_child.call_deferred(tg)


func _build_vdoor() -> void:
	if main.vault_door_open:
		return
	vdoor = StaticBody3D.new()
	vdoor.collision_layer = 1
	vdoor.position = Vector3(0, 0, -59)
	add_child(vdoor)
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(4.2, 4.0, 0.6)
	cs.shape = sh
	cs.position.y = 2.0
	vdoor.add_child(cs)
	Toon.add(vdoor, Toon.box(Vector3(4.0, 4.0, 0.4)), Color(0.3, 0.42, 0.5), Vector3(0, 2.0, 0))
	for y in [0.8, 3.2]:
		Toon.add(vdoor, Toon.box(Vector3(4.1, 0.25, 0.5)), Color(0.3, 0.3, 0.34), Vector3(0, y, 0))
	Toon.add(vdoor, Toon.cyl(0.35, 0.35, 0.3, 10), Color(1.0, 0.8, 0.3), Vector3(0, 2.0, 0.3), Vector3(90, 0, 0))
	Toon.add(vdoor, Toon.box(Vector3(0.12, 0.3, 0.1)), Color(0.15, 0.1, 0.05), Vector3(0, 1.95, 0.46))
	var p := to_global(Vector3(0, 0.5, -57.5))
	main.add_interactable(p, 2.6, "E  Unlock the door", _vault_unlock, func(): return is_instance_valid(vdoor) and not vdoor.is_queued_for_deletion() and main.vault_key)
	main.add_interactable(p, 2.6, "Locked. This vault's key must be somewhere nearby.", func(): main.play_sfx("tick"), func(): return is_instance_valid(vdoor) and not main.vault_key)


func _vault_unlock() -> void:
	main.vault_key = false
	main.vault_door_open = true
	main.play_sfx("chime")
	main.hud.show_message("Unlocked!", 2.0)
	main.save_game()
	var tw := vdoor.create_tween()
	tw.tween_property(vdoor, "position:y", -4.2, 1.2)
	tw.tween_callback(vdoor.queue_free)


func _process(delta: float) -> void:
	var t := Time.get_ticks_msec() * 0.001
	for i in flames.size():
		flames[i].scale = Vector3(1, 1.5 + sin(t * 11.0 + i * 1.7) * 0.2, 1)
	if water_mat:
		water_mat.albedo_color = Color(0.15, 0.4, 0.6).lerp(Color(0.25, 0.55, 0.75), 0.5 + 0.5 * sin(t * 1.5))
	if not main.in_cave or main.state != "play":
		return
	var lp := to_local(main.player.global_position)
	# Fell into the pit: back to the near edge, minus a heart-half.
	if lp.y < -5.0 and absf(lp.x) < 12.0 and lp.z < -38.0 and lp.z > -50.0:
		var back := Vector3(0, 0.3, -35.0) if lp.z > -44.0 or not main.vault_bridge else Vector3(0, 0.3, -53.0)
		main._teleport(to_global(back), main.cam_rig.yaw)
		main.player.take_damage(1, Vector3.ZERO, true)
		main.hud.show_message("Splash! Back up you go.", 1.5)
		return
	if fight == "idle" and not main.vault_cleared and lp.z < -64.0 and lp.y > -2.0 and absf(lp.x) < 13.0:
		_start_boss()
	elif fight == "on":
		if is_instance_valid(boss) and not boss.dead:
			main.hud.set_boss("The Ironshell", float(boss.health) / BOSS_HP)
			if boss.health <= BOSS_HP / 2 and not adds_spawned:
				adds_spawned = true
				var c := to_global(Vector3(0, 0, -74))
				for k in 2:
					main.spawn_enemy(c + Vector3(-6 + k * 12, 1, 4), c, 9.0, Color(0.95, 0.5, 0.4))
				main.hud.show_message("The Ironshell calls for help!", 2.0)
		bomb_timer -= delta
		if bomb_timer <= 0.0:
			bomb_timer = 9.0
			if main.bombs < 3:
				var c2 := to_global(Vector3(randf_range(-8, 8), 0.6, -74 + randf_range(-6, 6)))
				main.spawn_pickup("bomb", 2, c2, true)
		var alive: bool = is_instance_valid(boss) and not boss.dead
		if not alive:
			var centre := to_global(Vector3(0, 0, -74))
			for e in get_tree().get_nodes_in_group("enemies"):
				var off: Vector3 = e.global_position - centre
				if absf(off.x) < 13.0 and absf(off.z) < 13.0 and absf(off.y) < 6.0:
					alive = true
					break
		if not alive:
			_vault_win()


func _start_boss() -> void:
	fight = "on"
	shutter = StaticBody3D.new()
	shutter.collision_layer = 1
	shutter.position = Vector3(0, 4.5, -62)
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
	var centre := to_global(Vector3(0, 0, -76))
	var b := ShellbackScript.new()
	b.main = main
	b.home = centre
	b.home_radius = 10.0
	b.size = 2.6
	b.health = BOSS_HP
	b.position = centre + Vector3(0, 1, 0)
	main.add_child(b)
	boss = b
	main.hud.show_message("The Ironshell!\nShield its charge, or let it ram a pillar, then strike!", 3.5)


func _vault_win() -> void:
	fight = "done"
	main.vault_cleared = true
	main.hud.set_boss("", 0.0)
	main.play_sfx("pearl")
	main.hud.show_message("Tidewell Vault is cleared!\nA treasure chest appears.", 3.5)
	if is_instance_valid(shutter):
		var tw := shutter.create_tween()
		tw.tween_property(shutter, "position:y", 4.5, 0.8)
		tw.tween_callback(shutter.queue_free)
	_spawn_vault_prize()
	main.save_game()


func _spawn_vault_prize() -> void:
	main._chest(to_global(Vector3(0, 0, -82)), "vault_prize", "big_bomb_bag", 0)
	_glyph(Vector3(0, 0.05, -70))
	main.add_interactable(to_global(Vector3(0, 0.5, -70)), 2.0, "E  Leave the vault", main.exit_vault)
