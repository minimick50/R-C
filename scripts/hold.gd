extends "res://scripts/dungeon.gd"
## Rigger's Hold: a small dungeon under Hookspire, built around the Grapple Hook.
##
## Layout (local x/z, floor at y = 0):
##   A  entry hall    (0, 0)     14 x 14
##   B  chasm hall    (0, -26)   18 x 28   a 16 m drop crossed by hooking two rings
##   C  ledge hall    (0, -54)   20 x 20   the key sits on a high ledge, reached by grapple
##   D  King's den    (0, -80)   24 x 24   behind the locked door: the Barnacle King

const BarnacleScript = preload("res://scripts/barnacle.gd")

const R_ORIGIN := Vector3(700, 300, 1300)
const R_FLOOR := Color(0.5, 0.36, 0.24)
const R_WALL := Color(0.42, 0.3, 0.22)
const R_TRIM := Color(0.95, 0.75, 0.3)
const BOSS_HP := 16

var boss: Node3D
var rdoor: Node3D
var last_safe := Vector3(0, 0.3, -14)


func _ready() -> void:
	position = R_ORIGIN
	body = StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	add_child(body)
	_room(Vector2(0, 0), Vector2(14, 14), {"n": 4.0})
	_corridor(Vector2(0, -7), Vector2(0, -12), 4.0)
	_chasm_hall()
	_corridor(Vector2(0, -40), Vector2(0, -44), 4.0)
	_room(Vector2(0, -54), Vector2(20, 20), {"s": 4.0, "n": 4.0})
	_corridor(Vector2(0, -64), Vector2(0, -68), 4.0)
	_room(Vector2(0, -80), Vector2(24, 24), {"s": 4.0})
	var cap := MeshInstance3D.new()
	cap.mesh = Toon.box(Vector3(260, 0.5, 300))
	cap.material_override = Toon.unshaded(Color(0.08, 0.05, 0.03))
	cap.position = Vector3(0, H + 2.5, -40)
	add_child(cap)

	for p in [Vector3(-6.4, 3, 4), Vector3(6.4, 3, 4), Vector3(-8.4, 3, -16), Vector3(8.4, 3, -16),
			Vector3(-8.4, 3, -37), Vector3(8.4, 3, -37), Vector3(9.4, 3, -48), Vector3(9.4, 3, -60),
			Vector3(-11.4, 3, -72), Vector3(11.4, 3, -72), Vector3(-11.4, 3, -88), Vector3(11.4, 3, -88)]:
		_torch(p)
	_glyph(Vector3(0, 0.05, 4.5))
	main.add_interactable(to_global(Vector3(0, 0.5, 4.5)), 2.0, "E  Leave the hold", main.exit_hold)
	main._sign(body, Vector3(3.5, 0, 5.5), "\"Rigger's Hold\"\nWhere the old rigger kept his ropes and his rings.\nNo stairs past here. Only rings, and the nerve to swing for them.")
	for k in 3:
		Toon.add(body, Toon.torus(0.35, 0.55), Color(0.8, 0.68, 0.45), Vector3(-5, 0.12 + k * 0.25, -4), Vector3(90, 0, 0))

	var b := to_global(Vector3(0, 0, -37))
	main.spawn_crab(b + Vector3(-5, 1, 0), b, 3.0)
	main.spawn_crab(b + Vector3(5, 1, 0), b, 3.0)

	_ledge_hall()
	_build_rdoor()
	if main.hold_cleared:
		_spawn_prize_r()
	fight = "idle"


func _box(size: Vector3, pos: Vector3, color: Color, outline := false) -> void:
	var c := color
	if color == FLOOR:
		c = R_FLOOR
	elif color == WALL:
		c = R_WALL
	elif color == WALL.darkened(0.3):
		c = R_WALL.darkened(0.35)
	elif color == TRIM:
		c = R_TRIM
	super._box(size, pos, c, outline)


func _ring(post_base: Vector3, land: Vector3, face_toward: Vector3) -> void:
	Toon.add(body, Toon.cyl(0.13, 0.16, 2.6, 6), R_WALL.lightened(0.1), post_base + Vector3(0, 1.3, 0))
	var cs := CollisionShape3D.new()
	cs.shape = main._cyl_shape(0.18, 2.4)
	cs.position = post_base + Vector3(0, 1.2, 0)
	body.add_child(cs)
	var ring := Toon.add(body, Toon.torus(0.38, 0.58), R_TRIM, post_base + Vector3(0, 3.15, 0), Vector3(90, 0, 0))
	ring.material_override = Toon.mat(R_TRIM, false)
	var dir := face_toward - post_base
	ring.rotation.y = atan2(dir.x, dir.z)
	main.grapple.add_point(to_global(post_base + Vector3(0, 3.15, 0)), to_global(land))


func _chasm_hall() -> void:
	# Room B: walls like a 18 x 28 room, but the floor only covers the two ends.
	var x0 := -9.0
	var x1 := 9.0
	var z0 := -40.0
	var z1 := -12.0
	_box(Vector3(19, 1, 6.5), Vector3(0, -0.5, -15.25), FLOOR)
	_box(Vector3(19, 1, 6.5), Vector3(0, -0.5, -36.75), FLOOR)
	_box(Vector3(19, 1, 29), Vector3(0, H + 0.5, -26), WALL.darkened(0.3))
	_wall_x(z0, x0, x1, 4.0)
	_wall_x(z1, x0, x1, 4.0)
	_wall_z(x0, z0, z1, 0.0)
	_wall_z(x1, z0, z1, 0.0)
	_box(Vector3(19, 1, 17), Vector3(0, -14.5, -26), FLOOR.darkened(0.5))
	for x in [x0, x1]:
		_box(Vector3(1, 14, 17), Vector3(x, -7.0, -26), WALL.darkened(0.3))
	for z in [-18.3, -33.7]:
		_box(Vector3(18, 14, 0.6), Vector3(0, -7.5, z), WALL.darkened(0.3))
	var water := MeshInstance3D.new()
	water.mesh = Toon.box(Vector3(18, 0.1, 15))
	water.material_override = Toon.unshaded(Color(0.1, 0.22, 0.32))
	water.position = Vector3(0, -11.0, -26)
	add_child(water)
	for z in [-18.4, -33.6]:
		var mi := MeshInstance3D.new()
		mi.mesh = Toon.box(Vector3(18, 0.08, 0.4))
		mi.material_override = Toon.mat(R_TRIM, false)
		mi.position = Vector3(0, 0.04, z)
		body.add_child(mi)
	# A lone rock column in the middle of the drop, with a ring on top.
	var pillar := Vector3(-2.5, 0, -26)
	_box(Vector3(3.2, 15, 3.2), Vector3(pillar.x, -7.5, pillar.z), R_WALL.lightened(0.12), true)
	_ring(pillar + Vector3(-0.9, 0, -0.9), pillar + Vector3(0.2, 0.25, 0.6), Vector3(0, 0, -14))
	# The far ring hangs from a beam above the far ledge.
	_box(Vector3(18, 0.6, 0.6), Vector3(0, 7.0, -37.5), R_WALL.lightened(0.15), true)
	_ring(Vector3(2.5, 0, -38.6), Vector3(2.5, 0.25, -36.2), pillar)
	main._sign(body, Vector3(4.5, 0, -14.5), "No bridge. Just a drop to the black water.\nFace a brass ring and fire your Grapple (X).")


func _ledge_hall() -> void:
	# Room C: a tall ledge along the west wall holds the key chest.
	var top := 4.0
	_box(Vector3(6, top, 12), Vector3(-7, top * 0.5, -54), R_WALL.lightened(0.1), true)
	for k in 3:
		_box(Vector3(6.1, 0.15, 0.2), Vector3(-7, 1.2 + k * 1.6, -48.1), R_TRIM)
	_ring(Vector3(-4.6, top, -51.5), Vector3(-5.7, top + 0.25, -53.2), Vector3(5, 0, -50))
	main._chest(to_global(Vector3(-8, top, -56)), "hold_key", "hold_key", 0)
	for p in [Vector3(4, 1, -50), Vector3(4, 1, -58)]:
		main.spawn_pirate(to_global(p), to_global(Vector3(2, 0, -54)), 7.0)
	main.spawn_enemy(to_global(Vector3(0, 1, -54)), to_global(Vector3(2, 0, -54)), 7.0, Color(0.85, 0.55, 0.25))
	main._sign(body, Vector3(6.5, 0, -46), "The rigger hid his key up high,\nwhere only a hook could fetch it.")


func _build_rdoor() -> void:
	if main.hold_door_open:
		return
	rdoor = StaticBody3D.new()
	rdoor.collision_layer = 1
	rdoor.position = Vector3(0, 0, -66)
	add_child(rdoor)
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(4.2, 4.0, 0.6)
	cs.shape = sh
	cs.position.y = 2.0
	rdoor.add_child(cs)
	Toon.add(rdoor, Toon.box(Vector3(4.0, 4.0, 0.4)), R_WALL.darkened(0.2), Vector3(0, 2.0, 0))
	for y in [0.8, 3.2]:
		Toon.add(rdoor, Toon.box(Vector3(4.1, 0.25, 0.5)), Color(0.3, 0.3, 0.34), Vector3(0, y, 0))
	Toon.add(rdoor, Toon.cyl(0.35, 0.35, 0.3, 10), R_TRIM, Vector3(0, 2.0, 0.3), Vector3(90, 0, 0))
	Toon.add(rdoor, Toon.box(Vector3(0.12, 0.3, 0.1)), Color(0.15, 0.1, 0.05), Vector3(0, 1.95, 0.46))
	var p := to_global(Vector3(0, 0.5, -64.5))
	main.add_interactable(p, 2.6, "E  Unlock the door", _unlock_r, func(): return is_instance_valid(rdoor) and not rdoor.is_queued_for_deletion() and main.hold_key)
	main.add_interactable(p, 2.6, "Locked. The rigger's key is somewhere in this hold.", func(): main.play_sfx("tick"), func(): return is_instance_valid(rdoor) and not main.hold_key)


func _unlock_r() -> void:
	main.hold_key = false
	main.hold_door_open = true
	main.play_sfx("chime")
	main.hud.show_message("Unlocked!", 2.0)
	main.save_game()
	var tw := rdoor.create_tween()
	tw.tween_property(rdoor, "position:y", -4.2, 1.2)
	tw.tween_callback(rdoor.queue_free)


func _process(delta: float) -> void:
	var tt := Time.get_ticks_msec() * 0.001
	for i in flames.size():
		flames[i].scale = Vector3(1, 1.5 + sin(tt * 11.0 + i * 1.7) * 0.2, 1)
	if not main.in_cave or main.state != "play":
		return
	var p: CharacterBody3D = main.player
	var lp := to_local(p.global_position)
	if absf(lp.x) > 30.0 or lp.z > 10.0 or lp.z < -100.0:
		return
	if p.is_on_floor() and lp.y > -0.5 and lp.y < 1.0 and (lp.z > -18.0 or lp.z < -34.0):
		last_safe = lp + Vector3(0, 0.3, 0)
		if lp.z > -18.0:
			last_safe.z = minf(last_safe.z, -14.0)
		elif lp.z > -40.0:
			last_safe.z = maxf(last_safe.z, -37.5)
	if lp.y < -5.0 and lp.z < -17.0 and lp.z > -35.0:
		main._teleport(to_global(last_safe), main.cam_rig.yaw)
		p.take_damage(1, Vector3.ZERO, true)
		main.hud.show_message("Splash! Back up you go.", 1.5)
		return
	if fight == "idle" and not main.hold_cleared and lp.z < -70.0 and lp.y > -2.0 and absf(lp.x) < 13.0:
		_start_boss_r()
	elif fight == "on":
		if is_instance_valid(boss) and not boss.dead:
			main.hud.set_boss("The Barnacle King", float(boss.health) / BOSS_HP)
		else:
			_win_r()


func _start_boss_r() -> void:
	fight = "on"
	shutter = StaticBody3D.new()
	shutter.collision_layer = 1
	shutter.position = Vector3(0, 4.5, -67.5)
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
	var centre := to_global(Vector3(0, 0, -82))
	var b := BarnacleScript.new()
	b.main = main
	b.home = centre
	b.home_radius = 9.0
	b.health = BOSS_HP
	b.max_health = BOSS_HP
	b.position = centre + Vector3(0, 0.5, 0)
	main.add_child(b)
	boss = b
	main.hud.show_message("The Barnacle King!\nSwords bounce off its barnacles. Hook a plate with the Grapple!", 3.5)


func _win_r() -> void:
	fight = "done"
	main.hold_cleared = true
	main.glass += 150
	main.hud.set_boss("", 0.0)
	main.play_sfx("pearl")
	main.hud.show_message("Rigger's Hold is cleared! +150 sea glass\nA treasure chest appears.", 3.5)
	if is_instance_valid(shutter):
		var tw := shutter.create_tween()
		tw.tween_property(shutter, "position:y", 4.5, 0.8)
		tw.tween_callback(shutter.queue_free)
	_spawn_prize_r()
	main.save_game()


func _spawn_prize_r() -> void:
	main._chest(to_global(Vector3(0, 0, -88)), "hold_prize", "heart_container", 0)
	_glyph(Vector3(0, 0.05, -76))
	main.add_interactable(to_global(Vector3(0, 0.5, -76)), 2.0, "E  Leave the hold", main.exit_hold)
