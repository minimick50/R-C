extends Node3D
## A waterspout that forms at sea in heavy rain. It drifts toward the boat;
## get caught and it spins the boat around and soaks you. Two cannonballs
## burst it, and doubloons floats out of the spray.

const Toon = preload("res://scripts/toon.gd")

var main: Node
var size := 3.0
var hp := 2
var life := 50.0
var grow := 0.0
var dying := false
var hurt := 0.0
var drift := Vector3.ZERO
var rings: Array = []
var mat: StandardMaterial3D
var bite_cd := 0.0


func _ready() -> void:
	add_to_group("hittable")
	mat = Toon.unshaded(Color(0.85, 0.93, 1.0, 0.55), true)
	for i in 12:
		var r := lerpf(1.2, 4.2, pow(i / 11.0, 1.6))
		var ring := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = r * 1.08
		cm.bottom_radius = r * 0.92
		cm.height = 2.2
		cm.radial_segments = 10
		cm.rings = 1
		cm.cap_top = false
		cm.cap_bottom = false
		ring.mesh = cm
		ring.material_override = mat
		ring.position.y = 1.0 + i * 2.0
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(ring)
		rings.append(ring)
	var base := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 2.5
	tm.outer_radius = 4.5
	base.mesh = tm
	base.material_override = Toon.unshaded(Color(0.95, 0.98, 1.0, 0.6), true)
	base.position.y = 0.2
	add_child(base)
	rings.append(base)
	scale = Vector3(0.01, 0.01, 0.01)


func _process(delta: float) -> void:
	var t := Time.get_ticks_msec() * 0.001
	life -= delta
	hurt = maxf(hurt - delta, 0.0)
	bite_cd = maxf(bite_cd - delta, 0.0)
	if (life <= 0.0 or main.rain < 0.2) and not dying:
		dying = true
	grow = move_toward(grow, 0.0 if dying else 1.0, delta * 0.5)
	scale = Vector3(grow, grow, grow) if grow > 0.01 else Vector3.ONE * 0.01
	if dying and grow <= 0.0:
		queue_free()
		return
	for i in rings.size():
		var ring: Node3D = rings[i]
		ring.rotation.y = t * (3.0 - i * 0.12)
		ring.position.x = sin(t * 1.3 + i * 0.45) * i * 0.18
		ring.position.z = cos(t * 1.1 + i * 0.4) * i * 0.18
	mat.albedo_color = Color(0.85, 0.93, 1.0, 0.55).lerp(Color(1, 1, 1, 0.9), clampf(hurt * 2.0, 0.0, 1.0))
	# Drift slowly, leaning toward the boat.
	var boat: Node3D = main.boat
	var to_b: Vector3 = boat.global_position - global_position
	to_b.y = 0.0
	var dist := to_b.length()
	drift = drift.lerp(to_b.normalized() * 3.2 if dist > 0.1 else drift, clampf(delta * 0.3, 0.0, 1.0))
	global_position += drift * delta
	global_position.y = main.wave_height(global_position.x, global_position.z)
	if grow < 0.6 or not main.player.in_boat:
		return
	# Pull the boat in and spin it once it's close.
	if dist < 14.0:
		boat.global_position -= to_b.normalized() * (14.0 - dist) * 0.35 * delta
	if dist < 5.0:
		boat.heading += delta * 6.0
		if bite_cd <= 0.0:
			bite_cd = 1.6
			main.sea_bite(to_b.normalized())
			main.spawn_burst(boat.global_position + Vector3.UP * 2.0, Color(0.9, 0.97, 1.0), 20, 0.25)


func hit(_dir: Vector3, dmg: int) -> void:
	if dying or hurt > 0.25 or grow < 0.6:
		return
	if dmg < 3:
		return
	hp -= 1
	hurt = 0.6
	main.play_sfx("splash")
	main.spawn_burst(global_position + Vector3.UP * 3.0, Color(0.9, 0.97, 1.0), 30, 0.3)
	if hp <= 0:
		dying = true
		remove_from_group("hittable")
		main.on_waterspout_burst(global_position)
