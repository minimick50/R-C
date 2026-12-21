extends Node3D
## Buried caches: tarred map tins drift up while you sail. Each holds a scrawled map
## pointing to a spot on an island. Find the X in the sand and dig it up.

const Toon = preload("res://scripts/toon.gd")

const GOAL := 5
const ISLES := ["Home Isle", "Breezy Isle", "Stone Isle", "Ruin Isle", "Gull Rock", "Emberwick Isle", "Hookspire", "Wreckers' Reach", "Redsail Fort"]
const AUTHORS := ["One-Eyed Morrow", "a nervous cabin boy", "Granny Silt", "the cook of the Saltwife", "a Redsail deserter", "Captain Harrow", "someone with very bad spelling"]
const LANDMARKS := ["where the sand is softest", "just past the high-tide line", "where the gulls won't land", "a stone's throw from the water", "where I lost my boot"]

var main: Node
var tin: Node3D
var tin_t := 0.0
var tin_life := 0.0
var timer := 90.0
var mound: Node3D
var dig: Dictionary = {}
var t := 0.0


func _ready() -> void:
	timer = randf_range(60.0, 110.0)


func active() -> bool:
	return not dig.is_empty()


func _process(delta: float) -> void:
	t += delta
	if is_instance_valid(tin):
		_update_tin(delta)
	elif not active() and main.state == "play" and main.player.in_boat and main.pearls >= 1:
		timer -= delta
		if timer <= 0.0:
			timer = randf_range(110.0, 180.0)
			_spawn_tin()
	if is_instance_valid(mound):
		var glint: Node3D = mound.get_node("Glint")
		glint.scale = Vector3.ONE * (0.8 + sin(t * 5.0) * 0.35)
		glint.visible = main.player.global_position.distance_to(mound.global_position) < 60.0


func _open_water(p: Vector3, margin: float) -> bool:
	for isl in main.islands:
		if Vector2(p.x - isl.pos.x, p.z - isl.pos.z).length() < isl.r + margin:
			return false
	return absf(p.x) < 280.0 and absf(p.z) < 280.0


func _spawn_tin() -> void:
	var b: Node3D = main.boat
	var fwd: Vector3 = b.forward()
	for k in 20:
		var ang := randf_range(-0.7, 0.7)
		var p: Vector3 = b.global_position + fwd.rotated(Vector3.UP, ang) * randf_range(35.0, 60.0)
		p.y = 0.0
		if _open_water(p, 12.0):
			_build_tin(p)
			return


func _build_tin(p: Vector3) -> void:
	tin = Node3D.new()
	tin.name = "MapTin"
	main.add_child(tin)
	tin.global_position = p
	var tar := Color(0.16, 0.13, 0.11)
	Toon.add(tin, Toon.cyl(0.32, 0.32, 0.7, 12), tar, Vector3.ZERO, Vector3(0, 0, 90))
	for side in [-1, 1]:
		Toon.add(tin, Toon.cyl(0.34, 0.34, 0.06, 12), Color(0.55, 0.5, 0.42), Vector3(0.3 * side, 0, 0), Vector3(0, 0, 90), Vector3.ONE, false)
	Toon.add(tin, Toon.cyl(0.02, 0.02, 1.3, 4), Color(0.4, 0.3, 0.2), Vector3(0, 0.6, 0), Vector3.ZERO, Vector3.ONE, false)
	Toon.add(tin, Toon.box(Vector3(0.45, 0.28, 0.02)), Color(0.85, 0.2, 0.15), Vector3(0.23, 1.1, 0), Vector3.ZERO, Vector3.ONE, false)
	var beam := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.12
	cm.bottom_radius = 0.25
	cm.height = 9.0
	beam.mesh = cm
	beam.material_override = Toon.unshaded(Color(1.0, 0.5, 0.35, 0.25), true)
	beam.position.y = 4.5
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tin.add_child(beam)
	tin_life = 150.0
	tin_t = 0.0
	main.hud.show_message("Something red bobs on the waves ahead...", 2.5)


func _update_tin(delta: float) -> void:
	tin_t += delta
	tin_life -= delta
	var p := tin.global_position
	p += main.wind_dir * 0.6 * delta
	p.y = main.wave_height(p.x, p.z) + sin(tin_t * 2.0) * 0.06
	tin.global_position = p
	tin.rotation = Vector3(sin(tin_t * 1.3) * 0.25, tin_t * 0.3, cos(tin_t * 1.1) * 0.2)
	var who: Node3D = main.boat if main.player.in_boat else main.player
	var reach := 4.5 if main.player.in_boat else 2.2
	if Vector2(who.global_position.x - p.x, who.global_position.z - p.z).length() < reach and main.state == "play":
		tin.queue_free()
		tin = null
		_found_map()
		return
	if tin_life <= 0.0 or (tin_life < 100.0 and who.global_position.distance_to(p) > 220.0):
		tin.queue_free()
		tin = null


func _ground(x: float, z: float) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(Vector3(x, 40.0, z), Vector3(x, -2.0, z), 1)
	return main.get_world_3d().direct_space_state.intersect_ray(q)


func _pick_spot(isl: Dictionary) -> Vector3:
	var c: Vector3 = isl.pos
	for k in 60:
		var ang := randf() * TAU
		var d: float = isl.r * randf_range(0.3, 0.8)
		var x: float = c.x + cos(ang) * d
		var z: float = c.z + sin(ang) * d
		var hit := _ground(x, z)
		if hit.is_empty():
			continue
		var y: float = hit.position.y
		if y < 1.2 or y > 9.0 or hit.normal.y < 0.85:
			continue
		var p := Vector3(x, y, z)
		if not _flat_and_clear(p):
			continue
		var clear := true
		for it in main.interactables:
			if Vector2(it.pos.x - x, it.pos.z - z).length() < 4.0:
				clear = false
				break
		if clear:
			return p
	return Vector3.INF


func _flat_and_clear(p: Vector3) -> bool:
	for o in [Vector2(1.4, 0), Vector2(-1.4, 0), Vector2(0, 1.4), Vector2(0, -1.4)]:
		var h := _ground(p.x + o.x, p.z + o.y)
		if h.is_empty() or absf(h.position.y - p.y) > 0.35:
			return false
	var q := PhysicsShapeQueryParameters3D.new()
	var sh := SphereShape3D.new()
	sh.radius = 1.0
	q.shape = sh
	q.transform = Transform3D(Basis(), p + Vector3.UP * 1.4)
	q.collision_mask = 1
	return main.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()


func _compass(v: Vector3) -> String:
	var names := ["east", "south-east", "south", "south-west", "west", "north-west", "north", "north-east"]
	var a := atan2(v.z, v.x)
	var i := int(round(a / (TAU / 8.0))) % 8
	if i < 0:
		i += 8
	return names[i]


func _found_map() -> void:
	main.play_sfx("pearl")
	var choices: Array = []
	for isl in main.islands:
		if isl.name == "Redsail Fort" and not main.fort_freed:
			continue
		if isl.name == "Wreckers' Reach" and not main.reach_cleared:
			continue
		if ISLES.has(isl.name) and not choices.any(func(o): return o.name == isl.name):
			choices.append(isl)
	choices.shuffle()
	var spot := Vector3.INF
	var isl: Dictionary = {}
	for c in choices:
		spot = _pick_spot(c)
		if spot != Vector3.INF:
			isl = c
			break
	if spot == Vector3.INF:
		main.glass += 25
		main.hud.show_message("A map tin! The map inside is soaked through, but there are 25 doubloons in the bottom.", 3.5)
		return
	start_dig(str(isl.name), spot)
	var side := _compass(spot - isl.pos)
	var author: String = AUTHORS[randi() % AUTHORS.size()]
	var mark: String = LANDMARKS[randi() % LANDMARKS.size()]
	main.save_game()
	main.open_dialog("Map tin", ["Inside the tarred tin: a scrap of map, signed by %s." % author,
		"\"Buried it on the %s side of %s, %s. Look for the X.\"" % [side, isl.name, mark],
		"The spot is marked on your chart (M). Find the X in the sand and press E to dig."])


func start_dig(isle: String, spot: Vector3) -> void:
	dig = {"isle": isle, "x": spot.x, "y": spot.y, "z": spot.z}
	_build_mound()


func dig_pos() -> Vector3:
	return Vector3(dig.x, dig.y, dig.z)


func _build_mound() -> void:
	if is_instance_valid(mound):
		mound.queue_free()
	mound = Node3D.new()
	mound.name = "Cache"
	main.add_child(mound)
	mound.global_position = dig_pos()
	var sand := Color(0.78, 0.66, 0.45)
	Toon.add(mound, Toon.sphere(0.9, 14, 6), sand.darkened(0.12), Vector3(0, -0.15, 0), Vector3.ZERO, Vector3(1.0, 0.3, 1.0), false)
	for a in [45, -45]:
		Toon.add(mound, Toon.box(Vector3(1.3, 0.07, 0.18)), Color(0.6, 0.12, 0.1), Vector3(0, 0.08, 0), Vector3(0, a, 0), Vector3.ONE, false)
	Toon.add(mound, Toon.cyl(0.03, 0.04, 0.9, 5), Color(0.45, 0.32, 0.2), Vector3(0.75, 0.35, 0.2), Vector3(0, 0, -12), Vector3.ONE, false)
	var glint := Node3D.new()
	glint.name = "Glint"
	glint.position = Vector3(0, 0.9, 0)
	mound.add_child(glint)
	var star := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(0.45, 0.45)
	star.mesh = qm
	var sm := Toon.unshaded(Color(1.0, 0.92, 0.6, 0.85), true)
	sm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	sm.no_depth_test = false
	star.material_override = sm
	star.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	glint.add_child(star)
	var id := mound.get_instance_id()
	main.add_interactable(dig_pos(), 2.4, "E  Dig", func(): dig_up(), func(): return is_instance_valid(mound) and mound.get_instance_id() == id)


func dig_up() -> void:
	if not is_instance_valid(mound) or dig.is_empty():
		return
	var p := dig_pos()
	main.play_sfx("clang")
	main.shake_camera(0.25)
	main.spawn_burst(p + Vector3.UP * 0.3, Color(0.8, 0.68, 0.45), 24, 0.18)
	mound.queue_free()
	mound = null
	dig = {}
	main.caches_dug += 1
	var coins := randi_range(45, 90)
	main.glass += coins
	var extra := ""
	match randi() % 4:
		0:
			main.planks = mini(main.planks + 3, main.PLANK_CAP)
			extra = " and 3 planks"
		1:
			main.chain_shot = mini(main.chain_shot + 3, main.AMMO_CAP)
			extra = " and 3 chain shot"
		2:
			main.fire_shot = mini(main.fire_shot + 2, main.AMMO_CAP)
			extra = " and 2 fire shot"
		_:
			coins += 30
			main.glass += 30
	main.play_sfx("pearl")
	var msg := "You dig up a buried cache! %d doubloons%s.  (%d dug)" % [coins, extra, main.caches_dug]
	if main.caches_dug == GOAL:
		msg += "\nYou've earned the CASTAWAY sail dye! Switch dyes at Pell's."
		main.sail_dye = "Castaway"
		main.apply_sail()
	main.hud.show_message(msg, 4.5)
	main.save_game()
