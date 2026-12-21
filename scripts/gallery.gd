extends Node3D
## Skipper Tess's Cannon Gallery: a 60 second shooting challenge in the waters
## around Redsail Fort. Targets bob up around the boat; hit them with the cannon.

const Toon = preload("res://scripts/toon.gd")

const LENGTH := 60.0
const GOAL := 15
const MAX_TARGETS := 4

var main: Node
var centre := Vector3.ZERO
var state := ""   # "", "armed", "countdown", "running"
var timer := 0.0
var score := 0
var spawn_timer := 0.0
var targets: Array = []


class GalleryTarget:
	extends Node3D
	var gallery: Node
	var size := 1.5
	var gold := false
	var life := 5.5
	var rise := 0.0
	var hit_done := false
	var face: Node3D

	func _ready() -> void:
		add_to_group("hittable")
		face = Node3D.new()
		add_child(face)
		var ring_c := Color(1.0, 0.85, 0.25) if gold else Color(0.95, 0.2, 0.2)
		Toon.add(face, Toon.cyl(0.6, 0.8, 0.8, 12), Color(0.95, 0.95, 0.9), Vector3(0, -0.6, 0))
		Toon.add(face, Toon.cyl(0.07, 0.07, 1.6, 6), Color(0.35, 0.22, 0.12), Vector3(0, 0.4, 0))
		for k in 3:
			var r := 1.1 - k * 0.35
			Toon.add(face, Toon.cyl(r, r, 0.1 + k * 0.02, 18), ring_c if k % 2 == 0 else Color(0.97, 0.97, 0.95), Vector3(0, 1.6, 0), Vector3(90, 0, 0))
		if gold:
			var glow := Toon.add(face, Toon.sphere(0.2, 8, 4), Color(1, 1, 0.8), Vector3(0, 1.6, -0.12))
			glow.material_override = Toon.unshaded(Color(1, 1, 0.7))

	func _process(delta: float) -> void:
		life -= delta
		rise = move_toward(rise, 0.0 if life <= 0.0 or hit_done else 1.0, delta * 2.5)
		var m: Node = gallery.main
		var wy: float = m.wave_height(global_position.x, global_position.z)
		global_position.y = wy + lerpf(-3.5, 0.0, rise)
		var to: Vector3 = m.boat.global_position - global_position
		to.y = 0.0
		if to.length() > 0.1:
			face.rotation.y = atan2(to.x, to.z)
		face.rotation.z = sin(Time.get_ticks_msec() * 0.003 + position.x) * 0.08
		if (life <= 0.0 or hit_done) and rise <= 0.0:
			queue_free()

	func hit(_dir: Vector3, dmg: int) -> void:
		if hit_done or rise < 0.5 or dmg < 3:
			return
		hit_done = true
		remove_from_group("hittable")
		gallery.on_target_hit(self)


func _ready() -> void:
	set_process(true)


func arm() -> void:
	state = "armed"
	score = 0
	main.hud.show_message("Board your boat and sail out into the bay.\nThe gallery starts once you're on the water near the fort.", 4.0)


func cancel(reason: String) -> void:
	state = ""
	for tg in targets:
		if is_instance_valid(tg):
			tg.life = 0.0
	targets.clear()
	if reason != "":
		main.hud.show_message(reason, 3.0)


func _process(delta: float) -> void:
	if state == "":
		return
	var boat: Node3D = main.boat
	var d: Vector3 = boat.global_position - centre
	d.y = 0.0
	match state:
		"armed":
			if main.player.in_boat and d.length() < 80.0:
				state = "countdown"
				timer = 3.0
		"countdown":
			var before := int(ceil(timer))
			timer -= delta
			var now := int(ceil(timer))
			if now != before and now > 0:
				main.play_sfx("tick")
				main.hud.show_message("%d" % now, 0.8)
			if timer <= 0.0:
				state = "running"
				timer = LENGTH
				spawn_timer = 0.0
				main.play_sfx("chime")
				main.hud.show_message("FIRE!", 1.0)
		"running":
			timer -= delta
			if d.length() > 110.0:
				cancel("You sailed out of the gallery! Talk to Skipper Tess to try again.")
				return
			targets = targets.filter(func(x): return is_instance_valid(x))
			spawn_timer -= delta
			if spawn_timer <= 0.0 and targets.size() < MAX_TARGETS:
				spawn_timer = randf_range(0.7, 1.3)
				_spawn_target()
			if timer <= 0.0:
				_finish()


func _spawn_target() -> void:
	var boat: Node3D = main.boat
	var fwd: Vector3 = main.boat.forward()
	for i in 12:
		var a := randf_range(-1.4, 1.4)
		var dir := fwd.rotated(Vector3.UP, a)
		var p: Vector3 = boat.global_position + dir * randf_range(16.0, 32.0)
		var from_c := p - centre
		from_c.y = 0.0
		if from_c.length() < 22.0 or from_c.length() > 95.0:
			continue
		var tg := GalleryTarget.new()
		tg.gallery = self
		tg.gold = randf() < 0.15
		tg.life = 3.6 if tg.gold else 5.5
		main.add_child(tg)
		tg.global_position = Vector3(p.x, -3.0, p.z)
		targets.append(tg)
		main.play_sfx("splash")
		return


func on_target_hit(tg: Node3D) -> void:
	var pts := 3 if tg.gold else 1
	score += pts
	main.play_sfx("chime")
	main.spawn_burst(tg.global_position + Vector3.UP * 1.6, Color(1.0, 0.9, 0.4) if tg.gold else Color(1.0, 0.5, 0.4), 24, 0.18)
	if tg.gold:
		main.hud.show_message("Golden target! +3", 1.0)


func _finish() -> void:
	state = ""
	for tg in targets:
		if is_instance_valid(tg):
			tg.life = 0.0
	targets.clear()
	main.on_gallery_done(score)


func hud_text() -> String:
	if state == "running":
		return "Cannon Gallery   Score %d     %.0f s" % [score, maxf(timer, 0.0)]
	elif state == "armed":
		return "Cannon Gallery: board your boat near Redsail Fort"
	elif state == "countdown":
		return "Cannon Gallery: get ready!"
	return ""
