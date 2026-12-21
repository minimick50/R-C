extends Node3D
## The Brawler's Ring: an island arena run by Marlo. Five waves of foes.
## Win once for the Gale Blade (stronger sword), and again for doubloons.

const Toon = preload("res://scripts/toon.gd")
const TuftScript = preload("res://scripts/tuft.gd")

const CENTER := Vector3(170, 0, 150)
const R := 10.5
const WAVES := [
	[["gloop", 3]],
	[["crab", 2], ["gloop", 2]],
	[["shell", 1], ["moss", 1]],
	[["bird", 2], ["biggloop", 1]],
	[["shell", 1], ["moss", 1], ["crab", 1], ["huge", 1]],
]

var main: Node
var active := false
var wave := 0
var foes: Array = []
var gap := 0.0
var flags: Array = []
var t := 0.0


func build() -> void:
	var body: StaticBody3D = main._island(CENTER, 16.0, false, "Brawler's Ring")
	# Trampled dirt floor inside a rope ring.
	var sand := Color(0.66, 0.54, 0.4)
	Toon.add(body, Toon.cyl(R, R + 0.1, 0.1, 48), sand, Vector3(0, 1.88, 0), Vector3.ZERO, Vector3.ONE, false).material_override = Toon.mat_surface(sand, 2)
	for c in main.get_children():
		if c.get_script() == TuftScript and Vector2(c.position.x - CENTER.x, c.position.z - CENTER.z).length() < R + 0.3:
			c.queue_free()
	for c in body.get_children():
		if c.is_in_group("flowers") and Vector2(c.position.x, c.position.z).length() < R + 0.5:
			c.queue_free()
	var ring := TorusMesh.new()
	ring.inner_radius = R - 0.25
	ring.outer_radius = R + 0.1
	Toon.add(body, ring, Color(0.62, 0.52, 0.36), Vector3(0, 1.92, 0), Vector3.ZERO, Vector3(1, 0.3, 1), false)
	for k in 8:
		var a := k * TAU / 8.0 + PI / 8.0
		var pp := Vector3(cos(a) * (R + 1.6), 1.85, sin(a) * (R + 1.6))
		Toon.add(body, Toon.cyl(0.3, 0.38, 3.2, 7), Color(0.34, 0.25, 0.18), pp + Vector3(0, 1.6, 0), Vector3(0, k * 25, 0))
		Toon.add(body, Toon.cyl(0.5, 0.3, 0.35, 8), Color(0.2, 0.2, 0.22), pp + Vector3(0, 3.3, 0))
		var ember := Toon.add(body, Toon.sphere(0.32, 8, 4), Color(1.0, 0.55, 0.2), pp + Vector3(0, 3.5, 0), Vector3.ZERO, Vector3(1, 0.6, 1), false)
		ember.material_override = Toon.unshaded(Color(1.0, 0.6, 0.25))
		for rh in [1.0, 2.0]:
			var a2 := a + TAU / 8.0
			var pq := Vector3(cos(a2) * (R + 1.6), 1.85, sin(a2) * (R + 1.6))
			var mid := (pp + pq) * 0.5 + Vector3(0, rh - 0.15, 0)
			var span := pq - pp
			var rope := Toon.add(body, Toon.cyl(0.04, 0.04, span.length(), 5), Color(0.7, 0.6, 0.42), mid, Vector3.ZERO, Vector3.ONE, false)
			rope.basis = Basis.looking_at(span.normalized(), Vector3.UP) * Basis(Vector3.RIGHT, PI / 2.0)
		main._collider(body, pp + Vector3(0, 1.6, 0), main._cyl_shape(0.5, 3.2))
		var flag := Node3D.new()
		flag.position = pp + Vector3(0, 3.45, 0)
		body.add_child(flag)
		Toon.add(flag, Toon.cyl(0.04, 0.04, 1.6, 6), Color(0.45, 0.3, 0.16), Vector3(0, 0.8, 0))
		Toon.flag(flag, Vector2(1.25, 0.62), Color(0.76, 0.2, 0.17) if k % 2 == 0 else Color(0.92, 0.72, 0.3), Vector3(0.03, 1.28, 0), 0.0, Color(0.95, 0.9, 0.76) if k % 2 == 0 else Color(0.5, 0.14, 0.12), 2, Color(0.95, 0.9, 0.76), 0.0, 0.35)
		flags.append(flag)
	var host_pos := CENTER + Vector3(0, 1.85, R + 2.8)
	main._npc("brawler", host_pos, "Marlo", talk)
	main._sign(body, Vector3(3.2, 1.85, R + 3.4), "\"The Brawler's Ring\"\nFive waves. No leaving the ring!\nWin to earn Marlo's prize.")


func talk() -> void:
	if active:
		main.open_dialog("Marlo", ["Don't chat, FIGHT! Wave %d of %d!" % [wave, WAVES.size()]])
		return
	var pages: Array
	if not main.arena_won:
		pages = ["HAH! A challenger! Welcome to the Brawler's Ring.",
			"Five waves of beasts. Beat them all without stepping out of the ring, and the Gale Blade is yours. A sword that cuts like the wind itself!"]
	else:
		pages = ["Back for more, champion? Clear the ring again and I'll pay you 50 doubloons."]
	main.open_dialog("Marlo", pages, ["Bring it on!", "Not yet"], func(choice):
		if choice == 0:
			start())


func start() -> void:
	active = true
	wave = 0
	gap = 1.5
	main.play_sfx("squawk")
	main.hud.show_message("FIGHT!\nStay inside the ring!", 2.0)


func _spawn_wave() -> void:
	wave += 1
	foes.clear()
	var n := 0
	for group in WAVES[wave - 1]:
		for i in group[1]:
			var a := randf() * TAU
			var pos := CENTER + Vector3(cos(a) * 6.5, 2.8, sin(a) * 6.5)
			var foe: Node3D
			match group[0]:
				"gloop":
					foe = main.spawn_enemy(pos, CENTER, R, Color(0.85, 0.3, 0.3))
				"biggloop":
					foe = main.spawn_enemy(pos, CENTER, R, Color(0.85, 0.3, 0.3), 1.6)
				"huge":
					foe = main.spawn_enemy(pos, CENTER, R, Color(0.55, 0.15, 0.2), 2.2)
				"crab":
					foe = main.spawn_crab(pos, CENTER, R)
				"shell":
					foe = main.spawn_shellback(pos, CENTER, R)
				"bird":
					foe = main.spawn_divebird(CENTER, R * 0.6)
				"moss":
					foe = main.spawn_mossguard(pos, CENTER, R)
			foes.append(foe)
			main.spawn_burst(pos, Color(1.0, 0.9, 0.6), 14, 0.18)
			n += 1
	main.play_sfx("tick")
	main.hud.show_message("Wave %d / %d!" % [wave, WAVES.size()] if wave < WAVES.size() else "FINAL WAVE!", 2.0)


func _process(delta: float) -> void:
	t += delta
	for i in flags.size():
		flags[i].rotation.y = sin(t * 1.7 + i) * 0.35
	if not active:
		return
	var p: Node3D = main.player
	var d: Vector3 = p.global_position - CENTER
	d.y = 0.0
	if d.length() > R + 3.0 or p.in_boat or p.health <= 0:
		_fail()
		return
	foes = foes.filter(func(f): return is_instance_valid(f) and not f.dead)
	if foes.is_empty():
		gap -= delta
		if gap <= 0.0:
			if wave >= WAVES.size():
				_win()
			else:
				_spawn_wave()
				gap = 1.6


func _fail() -> void:
	active = false
	for f in foes:
		if is_instance_valid(f):
			f.queue_free()
	foes.clear()
	if main.player.health > 0:
		main.hud.show_message("You left the ring! Talk to Marlo to try again.", 3.0)


func _win() -> void:
	active = false
	main.play_sfx("pearl")
	main.hud.flash(Color(1, 1, 1, 0.6), 0.8)
	main.spawn_burst(main.player.global_position + Vector3.UP * 2.0, Color(1.0, 0.85, 0.35), 50, 0.2)
	if not main.arena_won:
		main.arena_won = true
		main.sword_level = 1
		main.player.set_blade(1)
		main.open_dialog("Marlo", ["WHAT A BRAWL! You're the new champion of the ring!",
			"This is the Gale Blade. It strikes twice as hard as that old sword. Wield it well!"], [],
			func(_c): main.hud.show_message("You got the Gale Blade!\nYour sword slashes hit twice as hard.", 4.0))
	else:
		main.glass += 50
		main.hud.show_message("Champion again! +50 doubloons", 3.0)
	main.save_game()
