extends Node3D
## Snapfin: a sea predator that circles its patch of ocean and rams boats.

const Toon = preload("res://scripts/toon.gd")

var main: Node
var center := Vector3.ZERO
var size := 1.2
var health := 2
var dead := false
var angle := 0.0
var speed := 7.0
var lunge := 0.0
var bite_cooldown := 0.0
var hurt_timer := 0.0
var visual: Node3D
var mat: ShaderMaterial
var heading := 0.0
var retreat := 0.0


func _ready() -> void:
	add_to_group("hittable")
	angle = randf() * TAU
	visual = Node3D.new()
	add_child(visual)
	mat = Toon.mat_unique(Color(0.3, 0.38, 0.55), true, 0.05)
	var body := MeshInstance3D.new()
	body.mesh = Toon.sphere(0.9, 16, 8)
	body.material_override = mat
	body.scale = Vector3(0.8, 0.55, 2.2)
	body.position.y = -0.35
	visual.add_child(body)
	var fin := PrismMesh.new()
	fin.size = Vector3(1.0, 1.2, 0.18)
	var f := MeshInstance3D.new()
	f.mesh = fin
	f.material_override = mat
	f.position = Vector3(0, 0.55, 0.2)
	f.rotation_degrees = Vector3(0, 90, 0)
	visual.add_child(f)
	for side in [-1.0, 1.0]:
		Toon.add(visual, Toon.sphere(0.12, 8, 4), Color(1.0, 0.9, 0.3), Vector3(0.42 * side, -0.1, -1.4), Vector3.ZERO, Vector3.ONE, false)
	Toon.add(visual, Toon.box(Vector3(0.9, 0.06, 0.3)), Color(0.95, 0.95, 0.95), Vector3(0, -0.4, -1.75), Vector3.ZERO, Vector3.ONE, false)
	visual.scale = Vector3.ONE * size


func _physics_process(delta: float) -> void:
	if dead:
		return
	hurt_timer = maxf(hurt_timer - delta, 0.0)
	bite_cooldown = maxf(bite_cooldown - delta, 0.0)
	var target_node: Node3D = main.boat if main.player.in_boat else main.player
	var tp := target_node.global_position
	var to_t := tp - global_position
	to_t.y = 0.0
	var hunting: bool = main.state == "play" and to_t.length() < 45.0 and (main.player.in_boat or main.player.swimming) and (tp - center).length() < 90.0
	var dir: Vector3
	retreat = maxf(retreat - delta, 0.0)
	if retreat > 0.0:
		dir = -to_t.normalized() if to_t.length() > 0.1 else Vector3.FORWARD
		global_position += dir * 12.0 * delta
	elif hunting:
		dir = to_t.normalized()
		var spd := 11.0 if lunge <= 0.0 else 20.0
		if to_t.length() < 9.0 and lunge <= 0.0 and bite_cooldown <= 0.0:
			lunge = 0.6
		lunge = maxf(lunge - delta, 0.0)
		global_position += dir * spd * delta
		if to_t.length() < 2.6 and bite_cooldown <= 0.0:
			bite_cooldown = 3.5
			retreat = 1.6
			lunge = 0.0
			main.sea_bite(to_t.normalized())
	else:
		angle += delta * speed / 18.0
		var goal := center + Vector3(cos(angle), 0, sin(angle)) * 18.0
		var d := goal - global_position
		d.y = 0.0
		dir = d.normalized()
		global_position += dir * minf(speed * delta, d.length())
	if dir.length() > 0.1:
		heading = lerp_angle(heading, atan2(-dir.x, -dir.z), clampf(6.0 * delta, 0.0, 1.0))
	rotation.y = heading
	var wy: float = main.wave_height(global_position.x, global_position.z)
	global_position.y = wy + (0.4 if lunge > 0.0 else 0.0)
	visual.rotation.z = sin(Time.get_ticks_msec() * 0.004) * 0.15
	mat.set_shader_parameter("flash", Color(1, 1, 1, clampf(hurt_timer * 3.0, 0.0, 1.0)))


func hit(dir: Vector3, dmg: int) -> void:
	if dead or hurt_timer > 0.2:
		return
	health -= dmg
	hurt_timer = 0.35
	global_position += dir * 2.0
	main.spawn_burst(global_position + Vector3.UP * 0.5, Color(1, 0.95, 0.5), 10, 0.15)
	if health <= 0:
		dead = true
		remove_from_group("hittable")
		main.spawn_burst(global_position, Color(0.9, 0.97, 1.0), 30, 0.3)
		main.play_sfx("pop")
		for i in 3:
			main.spawn_pickup("glass", 5, global_position + Vector3(randf_range(-1.5, 1.5), 0.5, randf_range(-1.5, 1.5)), false, true)
		var tw := create_tween()
		tw.tween_property(visual, "position:y", -3.0, 0.6)
		tw.tween_callback(queue_free)
