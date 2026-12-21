extends Node3D
## The Crimson Maw, Redsail flagship. Phase one: knock out its three deck guns
## with your cannon. Phase two: pull alongside, board, and duel Captain Redmane.

const Toon = preload("res://scripts/toon.gd")
const WakeTrail = preload("res://scripts/wake_trail.gd")
const FlagGunScript = preload("res://scripts/flaggun.gd")
const CaptainScript = preload("res://scripts/captain.gd")

const DECK_Y := 2.6
const GUNS := [[1.0, -5.0], [-1.0, -1.0], [1.0, 3.0]]

var main: Node
var phase := "guns"   # guns, board, duel, won
var guns: Array = []
var captain: Node3D
var crew: Array = []
var t := 0.0
var announced := false
var board_side := 1.0
var sails: Array = []


func _ready() -> void:
	add_to_group("flagships")
	var hull := Color(0.32, 0.18, 0.12)
	var trim := Color(0.75, 0.12, 0.12)
	var body := StaticBody3D.new()
	body.collision_layer = 1
	add_child(body)
	_block(body, Vector3(6.4, 4.2, 22.0), Vector3(0, 0.5, 0), hull, false)
	for pair in [["galleon_hull", hull], ["galleon_rail", hull.lightened(0.12)]]:
		var mi := Toon.add(self, Toon.model(pair[0]), pair[1], Vector3(0, DECK_Y - 2.3, -1.6), Vector3.ZERO, Vector3(7.0, 4.6, 27.0), false)
		mi.visibility_range_end = 0.0
	WakeTrail.attach(main, self, 12.0, 3.0, WakeTrail.ship_outline(12.5, 3.3, -1.8, 0.25), 2.2)
	Toon.add(self, Toon.box(Vector3(7.05, 0.3, 20.0)), trim, Vector3(0, 1.9, -0.5), Vector3.ZERO, Vector3.ONE, false)
	Toon.add(self, Toon.box(Vector3(6.2, 0.06, 21.6)), Color(0.62, 0.45, 0.28), Vector3(0, DECK_Y + 0.02, 0), Vector3.ZERO, Vector3.ONE, false)
	for k in 9:
		Toon.add(self, Toon.box(Vector3(6.1, 0.02, 0.05)), Color(0.45, 0.3, 0.18), Vector3(0, DECK_Y + 0.05, -10 + k * 2.4), Vector3.ZERO, Vector3.ONE, false)
	# Stern castle.
	_block(body, Vector3(6.4, 0.8, 4.6), Vector3(0, DECK_Y + 0.4, 8.7), hull.lightened(0.06))
	Toon.add(self, Toon.box(Vector3(6.3, 0.06, 4.5)), Color(0.62, 0.45, 0.28), Vector3(0, DECK_Y + 0.82, 8.7), Vector3.ZERO, Vector3.ONE, false)
	Toon.add(self, Toon.box(Vector3(6.52, 0.22, 4.72)), trim, Vector3(0, DECK_Y + 0.6, 8.7), Vector3.ZERO, Vector3.ONE, false)
	for side in [-1.0, 1.0]:
		for k in 3:
			var win := Toon.add(self, Toon.box(Vector3(0.05, 0.45, 0.6)), Color(1.0, 0.8, 0.4), Vector3(3.5 * side, DECK_Y - 0.6, 7.4 + k * 1.3), Vector3.ZERO, Vector3.ONE, false)
			win.material_override = Toon.unshaded(Color(1.0, 0.8, 0.4))
	# Rails keep everyone on deck.
	for side in [-1.0, 1.0]:
		_rail(body, Vector3(0.18, 1.0, 17.4), Vector3(3.05 * side, DECK_Y + 0.5, -2.1), hull.lightened(0.12))
	_rail(body, Vector3(6.2, 1.0, 0.18), Vector3(0, DECK_Y + 0.5, -10.8), hull.lightened(0.12))
	_rail(body, Vector3(6.2, 1.0, 0.18), Vector3(0, DECK_Y + 1.3, 10.95), hull.lightened(0.12))
	for side in [-1.0, 1.0]:
		_rail(body, Vector3(0.18, 1.0, 4.4), Vector3(3.05 * side, DECK_Y + 1.3, 8.7), hull.lightened(0.12))
	# Tall invisible walls (player-only layer) so knockback can't throw you overboard mid-duel.
	var walls := StaticBody3D.new()
	walls.collision_layer = 64
	walls.collision_mask = 0
	add_child(walls)
	for w in [[Vector3(0.3, 6.0, 22.0), Vector3(3.15, DECK_Y + 3.0, 0)], [Vector3(0.3, 6.0, 22.0), Vector3(-3.15, DECK_Y + 3.0, 0)], [Vector3(6.6, 6.0, 0.3), Vector3(0, DECK_Y + 3.0, -10.9)]]:
		var wc := CollisionShape3D.new()
		var wb := BoxShape3D.new()
		wb.size = w[0]
		wc.shape = wb
		wc.position = w[1]
		walls.add_child(wc)
	# Masts and big red sails.
	for k in 2:
		var z := -6.5 + k * 7.0
		var h := 11.0 - k * 1.5
		Toon.add(self, Toon.cyl(0.2, 0.26, h, 10), Color(0.3, 0.2, 0.12), Vector3(0, DECK_Y + h * 0.5, z))
		var col := CollisionShape3D.new()
		var cyl := CylinderShape3D.new()
		cyl.radius = 0.26
		cyl.height = 4.0
		col.shape = cyl
		col.position = Vector3(0, DECK_Y + 2.0, z)
		body.add_child(col)
		var sail := Node3D.new()
		sail.position = Vector3(0, DECK_Y + h * 0.62, z + 0.25)
		add_child(sail)
		var cloth := Toon.add(sail, Toon.sail_mesh(), Color(0.82, 0.14, 0.14), Vector3.ZERO, Vector3(0, 180, 0), Vector3(7.4 - k * 1.0, 5.6 - k * 0.7, 3.6))
		cloth.material_override = Toon.mat_cloth(Color(0.82, 0.14, 0.14), Color(0.96, 0.94, 0.88), Color(0, 0, 0, 0), 8.0, 4, Color(0.1, 0.08, 0.1), true)
		cloth.visibility_range_end = 0.0
		Toon.add(sail, Toon.cyl(0.09, 0.12, 8.0 - k * 1.0, 8), Color(0.3, 0.2, 0.12), Vector3(0, 2.85 - k * 0.35, -0.1), Vector3(0, 0, 90))
		var nest := Toon.add(self, Toon.model("crows_nest"), Color(0.42, 0.26, 0.16), Vector3(0, DECK_Y + h - 1.6, z), Vector3.ZERO, Vector3.ONE * 1.7, false)
		nest.visibility_range_end = 0.0
		Toon.add(self, Toon.cyl(0.82, 0.82, 0.14, 20), Color(0.75, 0.12, 0.12), Vector3(0, DECK_Y + h - 1.0, z), Vector3.ZERO, Vector3.ONE, false)
		var head := Vector3(0, DECK_Y + h - 0.2, z)
		for side in [-1.0, 1.0]:
			for dz in [-1.2, 0.0, 1.2]:
				_rope(head + Vector3(0, -1.0, 0), Vector3(3.1 * side, DECK_Y + 1.0, z + dz))
		sails.append(sail)
	_rope(Vector3(0, DECK_Y + 10.8, -6.5), Vector3(0, DECK_Y + 0.9, -13.8))
	_rope(Vector3(0, DECK_Y + 9.3, 0.5), Vector3(0, DECK_Y + 10.0, -6.5))
	_rope(Vector3(0, DECK_Y + 9.3, 0.5), Vector3(0, DECK_Y + 1.6, 10.6))
	# The sea-beast figurehead that gives the Maw its name.
	var maw := Node3D.new()
	maw.position = Vector3(0, 3.3, -15.7)
	maw.scale = Vector3.ONE * 1.9
	add_child(maw)
	for pair in [["maw_head", Color(0.72, 0.14, 0.12)], ["maw_teeth", Color(0.95, 0.9, 0.78)]]:
		var mm := Toon.add(maw, Toon.model(pair[0]), pair[1], Vector3.ZERO, Vector3.ZERO, Vector3.ONE, false)
		mm.visibility_range_end = 0.0
	for side in [-1.0, 1.0]:
		var eye := Toon.add(maw, Toon.sphere(0.16, 10, 5), Color(1.0, 0.85, 0.2), Vector3(0.5 * side, 0.6, -0.42), Vector3.ZERO, Vector3.ONE, false)
		eye.material_override = Toon.unshaded(Color(1.0, 0.86, 0.25))
		Toon.add(maw, Toon.sphere(0.07, 8, 4), Color(0.1, 0.05, 0.05), Vector3(0.53 * side, 0.6, -0.55), Vector3.ZERO, Vector3(0.6, 1.4, 0.6), false)
	# Stern lanterns.
	for side in [-1.0, 1.0]:
		var lp := Vector3(2.7 * side, DECK_Y + 0.8, 10.8)
		Toon.add(self, Toon.cyl(0.07, 0.09, 2.2, 8), Color(0.18, 0.18, 0.2), lp + Vector3(0, 1.1, 0), Vector3.ZERO, Vector3.ONE, false)
		var lan := Node3D.new()
		lan.position = lp + Vector3(0, 2.5, 0)
		lan.scale = Vector3.ONE * 1.8
		add_child(lan)
		Toon.add(lan, Toon.model("lantern_frame"), Color(0.18, 0.18, 0.2), Vector3.ZERO, Vector3.ZERO, Vector3.ONE, false)
		var gl := Toon.add(lan, Toon.model("lantern_glass"), Color(1.0, 0.8, 0.4), Vector3.ZERO, Vector3.ZERO, Vector3.ONE, false)
		gl.material_override = Toon.unshaded(Color(1.0, 0.82, 0.45))
	var flag := Toon.add(self, Toon.box(Vector3(0.05, 0.8, 1.5)), Color(0.1, 0.08, 0.1), Vector3(0, DECK_Y + 11.6, -6.5 + 0.8), Vector3.ZERO, Vector3.ONE, false)
	flag.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for p in [Vector3(-2.2, DECK_Y, 5.0), Vector3(2.3, DECK_Y, -9.5)]:
		Toon.add(self, Toon.model("barrel_body"), Color(0.55, 0.38, 0.22), p + Vector3(0, 0.45, 0), Vector3.ZERO, Vector3(0.9, 0.9, 0.9))
		Toon.add(self, Toon.model("barrel_hoops"), Color(0.3, 0.28, 0.28), p + Vector3(0, 0.45, 0), Vector3.ZERO, Vector3(0.9, 0.9, 0.9), false)
	for g in GUNS:
		var gun := FlagGunScript.new()
		gun.main = main
		gun.ship = self
		gun.side = g[0]
		gun.position = Vector3(2.35 * g[0], DECK_Y - 1.2, g[1])
		add_child(gun)
		guns.append(gun)


func _block(body: StaticBody3D, size: Vector3, pos: Vector3, color: Color, visible_box := true) -> void:
	if visible_box:
		Toon.add(self, Toon.box(size), color, pos)
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = size
	cs.shape = bx
	cs.position = pos
	body.add_child(cs)


func _rope(a: Vector3, b: Vector3) -> void:
	var mi := Toon.add(self, Toon.cyl(0.025, 0.025, a.distance_to(b), 4), Color(0.25, 0.2, 0.15), (a + b) * 0.5, Vector3.ZERO, Vector3.ONE, false)
	var dir := (b - a).normalized()
	var axis := Vector3.UP.cross(dir)
	if axis.length() > 0.001:
		mi.basis = Basis(axis.normalized(), Vector3.UP.angle_to(dir))
	mi.visibility_range_end = 260.0


func _rail(body: StaticBody3D, size: Vector3, pos: Vector3, color: Color) -> void:
	Toon.add(self, Toon.box(Vector3(size.x, 0.14, size.z)), color, pos + Vector3(0, size.y * 0.5 - 0.07, 0), Vector3.ZERO, Vector3.ONE, false)
	var posts := int(maxf(size.x, size.z) / 1.6)
	for i in posts + 1:
		var f := float(i) / float(posts) - 0.5
		var off := Vector3(size.x * f, 0, 0) if size.x > size.z else Vector3(0, 0, size.z * f)
		Toon.add(self, Toon.box(Vector3(0.14, size.y, 0.14)), color, pos + off, Vector3.ZERO, Vector3.ONE, false)
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = size + Vector3(0, 0.6, 0)
	cs.shape = bx
	cs.position = pos + Vector3(0, 0.3, 0)
	body.add_child(cs)


func _process(delta: float) -> void:
	t += delta
	for i in sails.size():
		sails[i].rotation.y = sin(t * 0.8 + i) * 0.05
	var boat: Node3D = main.boat
	var d := Vector2(boat.global_position.x - global_position.x, boat.global_position.z - global_position.z).length()
	match phase:
		"guns":
			if main.player.in_boat and d < 75.0:
				if not announced:
					announced = true
					main.hud.show_message("The Crimson Maw, Redsail flagship!\nKnock out its three deck guns with your cannon.", 4.0)
				var hp := 0
				for g in guns:
					hp += maxi(g.health, 0)
				main.hud.set_boss("The Crimson Maw", float(hp) / (FlagGunScript.MAX_HP * guns.size()))
			elif announced and d > 85.0:
				announced = false
				main.hud.set_boss("", 0.0)
		"duel":
			var p: Vector3 = main.player.global_position - global_position
			if main.player.countering > 0.0:
				return
			if main.player.in_boat or p.y < DECK_Y - 1.0 or absf(p.x) > 4.0 or absf(p.z) > 13.0 or main.player.health <= 0:
				_reset_duel()


func on_gun_lost() -> void:
	for g in guns:
		if not g.dead:
			return
	phase = "board"
	main.hud.set_boss("", 0.0)
	main.play_sfx("chime")
	main.hud.show_message("The Maw's guns are silent!\nPull alongside and board her (E).", 4.0)


func can_board() -> bool:
	return phase == "board" or (phase == "won" and main.player.in_boat)


func set_beaten() -> void:
	phase = "won"
	for g in guns:
		g.dead = true
		g.remove_from_group("hittable")
		g.barrel.rotation_degrees = Vector3(0, 0, -25 * g.side)


func board() -> void:
	var boat: Node3D = main.boat
	board_side = 1.0 if boat.global_position.x >= global_position.x else -1.0
	main._leave_boat()
	boat.global_position = global_position + Vector3(board_side * 7.5, 0, 2.0)
	boat.speed = 0.0
	main.player.global_position = global_position + Vector3(board_side * 1.6, DECK_Y + 0.4, 2.0)
	main.player.velocity = Vector3.ZERO
	main.player.facing = Vector3(0, 0, -1)
	main.cam_rig.yaw = 0.0
	if phase == "board":
		_start_duel()


func _start_duel() -> void:
	phase = "duel"
	captain = CaptainScript.new()
	captain.main = main
	captain.ship = self
	captain.area_center = global_position + Vector3(0, DECK_Y, -2.0)
	captain.area_half = Vector2(2.4, 7.6)
	add_child(captain)
	captain.global_position = global_position + Vector3(0, DECK_Y + 0.3, -9.0)
	main.play_sfx("roar")
	main.open_dialog("Captain Redmane", ["So you're the one sinking my sloops. Bold, for a sailor in a bathtub.", "Draw your blade! Nobody boards the Crimson Maw and leaves dry!"])


func summon_crew() -> void:
	main.hud.show_message("Redmane whistles for his crew!", 2.0)
	for z in [-9.0, 5.0]:
		var home: Vector3 = global_position + Vector3(0, DECK_Y, z * 0.6)
		var pr: Node3D = main.spawn_pirate(global_position + Vector3(0, DECK_Y + 0.5, z), home, 8.0)
		crew.append(pr)


func _clear_crew() -> void:
	for c in crew:
		if is_instance_valid(c) and not c.dead:
			c.queue_free()
	crew.clear()


func _reset_duel() -> void:
	if main.player.health > 0:
		main.hud.show_message("You were driven off the Crimson Maw! Board again to finish the duel.", 3.0)
	if is_instance_valid(captain):
		captain.queue_free()
	captain = null
	_clear_crew()
	main.hud.set_boss("", 0.0)
	phase = "board"


func on_captain_defeated(pos: Vector3) -> void:
	phase = "won"
	_clear_crew()
	main.on_flagship_won(self, pos)


func return_to_boat() -> void:
	var boat: Node3D = main.boat
	boat.global_position = global_position + Vector3(board_side * 7.5, 0, 2.0)
	boat.speed = 0.0
	main._board_boat()
