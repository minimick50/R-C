extends Node
## The sailor's guns: aiming, firing and reloading.

const ShotScript = preload("res://scripts/shot.gd")

const SPECS := {
	"Flintlock": {"reload": 1.0, "speed": 95.0, "gravity": 0.0, "life": 0.6, "kind": "ball", "desc": "A trusty pistol. One sure shot, then reload."},
	"Crossbow": {"reload": 1.4, "speed": 48.0, "gravity": 6.0, "life": 1.6, "kind": "bolt", "pierce": 1, "desc": "Bolts punch through one foe into the next. Fire one through a flame and it burns."},
	"Blunderbuss": {"reload": 2.0, "speed": 70.0, "gravity": 0.0, "life": 0.2, "kind": "pellet", "desc": "A fistful of shot. Hits everything in a short cone and shoves it back."},
	"Gale Blaster": {"reload": 0.8, "speed": 40.0, "gravity": 0.0, "life": 1.2, "kind": "gale", "desc": "A Windsmith relic. Fires a bolt of bottled storm that bursts on impact."},
}
const ORDER := ["Flintlock", "Crossbow", "Blunderbuss", "Gale Blaster"]
const UPGRADES := {
	"Flintlock": {"name": "Rifled Barrel", "price": 100, "desc": "hits harder and flies faster", "mods": {"damage": 3, "speed": 130.0, "life": 0.55}},
	"Crossbow": {"name": "Repeater Crank", "price": 140, "desc": "reloads far faster, bolts pierce two foes", "mods": {"reload": 0.8, "pierce": 2}},
	"Blunderbuss": {"name": "Bell Mouth", "price": 160, "desc": "a longer, wider blast and a quicker reload", "mods": {"reload": 1.6, "range": 17.0, "cone": 0.8}},
	"Gale Blaster": {"name": "Overcharge", "price": 180, "desc": "fires almost twice as fast", "mods": {"reload": 0.45}},
}

var main: Node
var owned: Array = ["Flintlock"]
var upgraded: Array = []
var current := "Flintlock"
var cooldown := 0.0
var flash := 0.0


func has_any() -> bool:
	return not owned.is_empty()


func give(weapon: String) -> void:
	if not owned.has(weapon):
		owned.append(weapon)
	current = weapon
	if main.player:
		main.player.show_gun(current)


func select(weapon: String) -> void:
	if not owned.has(weapon) or weapon == current:
		return
	current = weapon
	cooldown = maxf(cooldown, 0.25)
	main.play_sfx("tick")
	main.player.show_gun(current)


func cycle(step := 1) -> void:
	if owned.size() < 2:
		return
	var list: Array = ORDER.filter(func(w): return owned.has(w))
	select(list[wrapi(list.find(current) + step, 0, list.size())])


func spec(weapon: String) -> Dictionary:
	var sp: Dictionary = SPECS[weapon].duplicate()
	if upgraded.has(weapon):
		sp.merge(UPGRADES[weapon].mods, true)
	return sp


func label(weapon: String) -> String:
	return weapon + (" +" if upgraded.has(weapon) else "")


func reload_frac() -> float:
	var r: float = spec(current).reload
	return clampf(1.0 - cooldown / r, 0.0, 1.0)


func _process(delta: float) -> void:
	cooldown = maxf(cooldown - delta, 0.0)
	flash = maxf(flash - delta, 0.0)
	if main.state != "play" or not main.player.controls_enabled:
		return
	for i in ORDER.size():
		if Input.is_action_just_pressed("weapon_%d" % (i + 1)):
			select(ORDER[i])
	if Input.is_action_just_pressed("weapon_next"):
		cycle(1)


func aim_point() -> Vector3:
	## Where the crosshair is pointing in the world.
	var cam: Camera3D = main.cam_rig.cam
	var from := cam.global_position + cam.global_transform.basis.x * cam.h_offset + cam.global_transform.basis.y * cam.v_offset
	var dir := -cam.global_transform.basis.z
	var q := PhysicsRayQueryParameters3D.create(from + dir * 1.5, from + dir * 90.0, 1 | 8)
	var res := cam.get_world_3d().direct_space_state.intersect_ray(q)
	if not res.is_empty():
		return res.position
	# Nothing solid: aim at the closest hittable near the crosshair line.
	var best := from + dir * 60.0
	var best_d := 1.2
	for e in main.get_tree().get_nodes_in_group("hittable"):
		var size: float = e.size if "size" in e else 1.0
		var c: Vector3 = e.global_position + Vector3.UP * float(e.get_meta("hit_offset", 0.6 * size))
		var along := (c - from).dot(dir)
		if along < 2.0 or along > 80.0:
			continue
		var off := (from + dir * along).distance_to(c) / (0.6 + size * 0.5)
		if off < best_d:
			best_d = off
			best = c
	return best


func fire() -> bool:
	if cooldown > 0.0 or not owned.has(current):
		if cooldown > 0.0:
			main.play_sfx("tick")
		return false
	var sp := spec(current)
	cooldown = sp.reload
	flash = 0.12
	var muzzle: Vector3 = main.player.muzzle_position()
	var target := aim_point()
	var dir := (target - muzzle).normalized()
	if current == "Blunderbuss":
		_blast(muzzle, dir)
	else:
		_spawn(sp, muzzle, dir)
	main.player.recoil()
	match current:
		"Flintlock":
			main.play_sfx("boom")
			main.shake_camera(0.08)
		"Crossbow":
			main.play_sfx("swing")
		"Blunderbuss":
			main.play_sfx("boom")
			main.shake_camera(0.25)
		"Gale Blaster":
			main.play_sfx("whirr")
			main.shake_camera(0.06)
	if current != "Crossbow":
		main.spawn_burst(muzzle + dir * 0.3, Color(0.85, 0.85, 0.82) if current != "Gale Blaster" else Color(0.6, 0.95, 1.0), 10, 0.1)
	return true


func _spawn(sp: Dictionary, muzzle: Vector3, dir: Vector3) -> Node3D:
	var s := ShotScript.new()
	s.main = main
	s.kind = sp.kind
	s.velocity = dir * float(sp.speed)
	s.gravity = sp.gravity
	s.life = sp.life
	s.pierce = int(sp.get("pierce", 0))
	s.damage = int(sp.get("damage", 2))
	main.add_child(s)
	s.global_position = muzzle
	return s


func _blast(muzzle: Vector3, dir: Vector3) -> void:
	# One hit per target in a cone, plus pellets for show.
	var flat := Vector3(dir.x, 0, dir.z).normalized()
	var bsp := spec("Blunderbuss")
	var reach: float = bsp.get("range", 13.0)
	var cone: float = bsp.get("cone", 0.86)
	for e in main.get_tree().get_nodes_in_group("hittable"):
		var size: float = e.size if "size" in e else 1.0
		var c: Vector3 = e.global_position + Vector3.UP * float(e.get_meta("hit_offset", 0.6 * size))
		var to := c - muzzle
		var dist := to.length()
		if dist > reach + size or dist < 0.01:
			continue
		if to.normalized().dot(dir) < cone and dist > 2.0 + size:
			continue
		var q := PhysicsRayQueryParameters3D.create(muzzle, c, 1)
		if not main.get_world_3d().direct_space_state.intersect_ray(q).is_empty():
			continue
		main.hitting_shot = self
		e.hit(Vector3(to.x, 0, to.z).normalized() if Vector2(to.x, to.z).length() > 0.05 else flat, 2)
		main.hitting_shot = null
		main.spawn_burst(c, Color(1.0, 0.85, 0.55), 8, 0.1)
	for k in 7:
		var d := dir.rotated(Vector3.UP, randf_range(-0.22, 0.22)).rotated(flat.cross(Vector3.UP).normalized(), randf_range(-0.1, 0.1))
		var s := _spawn(bsp, muzzle, d)
		s.damage = 0
		s.hit_list = main.get_tree().get_nodes_in_group("hittable")
