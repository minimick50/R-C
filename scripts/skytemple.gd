extends Node3D
## The Sky Temple: a chain of floating islands high above Windspire Islet.
## Ride the great updraft, then glide (Feather Cape) from isle to isle.
## The Thunderhawk guards the shrine at the top.

const Toon = preload("res://scripts/toon.gd")
const UpdraftScript = preload("res://scripts/updraft.gd")
const HawkScript = preload("res://scripts/thunderhawk.gd")

const BASE := Vector3(-60, 0, 200)
# Floating isles: centre (top surface height in y) and radius.
const ISLES := [
	{"c": Vector3(-60, 48, 186), "r": 7.0},
	{"c": Vector3(-46, 57, 170), "r": 7.5},
	{"c": Vector3(-60, 66, 148), "r": 12.0},
]

var main: Node
var hawk: Node3D
var exit_spot := Vector3.ZERO


func build() -> void:
	var body: StaticBody3D = main._island(BASE, 10.0, false, "Windspire Islet")
	main._sign(body, Vector3(3.5, 1.85, 6.5), "\"Windspire\"\nThe great wind rises to the Sky Temple.\nOnly those with wings can cross between the sky isles.\n(Hold Jump in the air to glide.)")
	_vent(BASE + Vector3(0, 1.85, 0), 54.0)
	for k in 4:
		var a := k * TAU / 4.0 + 0.4
		main._rock(body, Vector3(cos(a) * 5.5, 1.85, sin(a) * 5.5), 0.9)
	# Sky isles.
	for i in ISLES.size():
		_sky_isle(ISLES[i].c, ISLES[i].r, i)
	_vent(ISLES[0].c + Vector3(-1.5, 0, -2.0), 13.0)
	_vent(ISLES[1].c + Vector3(2.0, 0, -2.5), 13.0)
	# Foes on the way up.
	var c0: Vector3 = ISLES[0].c
	main.spawn_enemy(c0 + Vector3(3, 1.0, 2), c0, 5.0, Color(0.55, 0.75, 1.0))
	main.spawn_enemy(c0 + Vector3(-3, 1.0, 3), c0, 5.0, Color(0.55, 0.75, 1.0))
	main.spawn_divebird(c0, 4.5, c0.y)
	var c1: Vector3 = ISLES[1].c
	main.spawn_shellback(c1 + Vector3(-2, 1.0, 3), c1, 5.0)
	main.spawn_crab(c1 + Vector3(3, 1.0, 2), c1, 5.0)
	# The shrine on the top isle.
	var top: Vector3 = ISLES[2].c
	var shrine := StaticBody3D.new()
	shrine.position = top
	main.add_child(shrine)
	for k in 6:
		var a := k * TAU / 6.0
		var pp := Vector3(cos(a) * 10.8, 0, sin(a) * 10.8)
		Toon.add(shrine, Toon.cyl(0.5, 0.6, 4.5, 10), Color(0.86, 0.84, 0.8), pp + Vector3(0, 2.25, 0))
		Toon.add(shrine, Toon.box(Vector3(1.5, 0.35, 1.5)), Color(0.45, 0.65, 0.95), pp + Vector3(0, 4.6, 0))
		main._collider(shrine, pp + Vector3(0, 2.25, 0), main._cyl_shape(0.55, 4.5))
	Toon.add(shrine, Toon.cyl(3.0, 3.4, 0.4, 24), Color(0.78, 0.8, 0.9), Vector3(0, 0.2, 0))
	main._collider(shrine, Vector3(0, 0.2, 0), main._cyl_shape(3.3, 0.4))
	var ring := TorusMesh.new()
	ring.inner_radius = 2.4
	ring.outer_radius = 2.7
	Toon.add(shrine, ring, Color(0.45, 0.65, 0.95), Vector3(0, 0.42, 0), Vector3.ZERO, Vector3(1, 0.3, 1), false)
	exit_spot = top + Vector3(0, 0.45, 0)
	if main.sky_cleared:
		_spawn_rewards()
	else:
		hawk = HawkScript.new()
		hawk.main = main
		hawk.arena_center = top
		hawk.arena_r = ISLES[2].r
		main.add_child.call_deferred(hawk)


func _vent(pos: Vector3, h: float) -> void:
	var v := UpdraftScript.new()
	v.main = main
	v.height = h
	v.position = pos
	main.add_child(v)


func _sky_isle(c: Vector3, r: float, idx: int) -> void:
	var body := StaticBody3D.new()
	body.position = c
	body.collision_layer = 1
	body.collision_mask = 0
	main.add_child(body)
	var grass := Color(0.5, 0.85, 0.55) if idx < 2 else Color(0.52, 0.6, 0.86)
	Toon.add(body, Toon.cyl(r, r * 0.92, 1.0, 24), grass, Vector3(0, -0.5, 0))
	Toon.add(body, Toon.cyl(r * 0.92, r * 0.25, r * 0.9, 20), Color(0.6, 0.55, 0.6), Vector3(0, -1.0 - r * 0.45, 0))
	Toon.add(body, Toon.cyl(r * 0.3, 0.05, r * 0.6, 10), Color(0.5, 0.46, 0.52), Vector3(0, -1.0 - r * 0.9 - r * 0.3, 0))
	main._collider(body, Vector3(0, -0.5, 0), main._cyl_shape(r, 1.0))
	# Little cloud puffs under each isle.
	for k in 5:
		var a := k * TAU / 5.0 + idx
		var cp := Vector3(cos(a) * r * 0.9, -2.0 - (k % 2) * 1.2, sin(a) * r * 0.9)
		var cl := Toon.add(body, Toon.sphere(1.6, 10, 5), Color(1, 1, 1), cp, Vector3.ZERO, Vector3(1.6, 0.8, 1.2), false)
		cl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for k in int(r * 1.5):
		var a := randf() * TAU
		var d := sqrt(randf()) * r * 0.85
		var tp := Vector3(cos(a) * d, 0, sin(a) * d)
		Toon.add(body, Toon.cyl(0.0, 0.12, 0.35, 4), grass.darkened(0.15), tp + Vector3(0, 0.15, 0), Vector3.ZERO, Vector3.ONE, false)


func _spawn_rewards() -> void:
	var top: Vector3 = ISLES[2].c
	main._chest(top + Vector3(0, 0.45, -5.0), "sky_prize", "heart_container", 0)
	main.add_interactable(exit_spot, 2.6, "E  Ride the wind back down", func():
		main._teleport(BASE + Vector3(0, 2.3, 6.0), 0.0)
		main.hud.flash(Color(1, 1, 1, 1), 0.8))
	var glyph := MeshInstance3D.new()
	glyph.mesh = Toon.cyl(2.2, 2.2, 0.05, 24)
	glyph.material_override = Toon.unshaded(Color(0.6, 0.85, 1.0, 0.55), true)
	main.add_child(glyph)
	glyph.global_position = exit_spot + Vector3(0, 0.03, 0)


func on_hawk_defeated() -> void:
	_spawn_rewards()
