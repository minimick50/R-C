extends CharacterBody3D
## The Barnacle King: a giant crab crusted in barnacle plates. Swords bounce off
## the plates. Hook a plate with the Grapple to tear it off and daze the crab,
## then strike its soft shell while it reels. Shield its claw snap to knock it back.

const Toon = preload("res://scripts/toon.gd")
const FoamScript = preload("res://scripts/foamball.gd")

var main: Node
var home := Vector3.ZERO
var home_radius := 10.0
var size := 2.4
var max_health := 12
var health := 12
var dead := false
var plates := 3
var daze_dmg := 0
const DAZE_CAP := 4
var mode := "walk"        # walk, windup, snap, recoil (plates exposed), shake, dazed
var timer := 0.0
var spit_timer := 3.5
var snap_dir := Vector3.FORWARD
var snap_hit := false
var hurt := 0.0
var t := 0.0
var facing := Vector3(0, 0, 1)

var visual: Node3D
var claws: Array = []
var plate_nodes: Array = []
var legs: Array = []
var stars: Node3D
var mats: Array = []


func _ready() -> void:
	add_to_group("hittable")
	add_to_group("enemies")
	add_to_group("grapple_targets")
	set_meta("hit_offset", 1.2)
	collision_layer = 8
	collision_mask = 1
	var cs := CollisionShape3D.new()
	var sh := CylinderShape3D.new()
	sh.radius = 2.0
	sh.height = 2.6
	cs.shape = sh
	cs.position.y = 1.3
	add_child(cs)
	visual = Node3D.new()
	add_child(visual)
	var shell := Color(0.78, 0.33, 0.22)
	_part(Toon.sphere(1.0, 16, 8), shell, Vector3(0, 1.35, 0), Vector3.ZERO, Vector3(2.2, 1.1, 1.8))
	_part(Toon.sphere(1.0, 12, 6), shell.lightened(0.25), Vector3(0, 1.0, 0.25), Vector3.ZERO, Vector3(1.9, 0.6, 1.5))
	for side in [-1.0, 1.0]:
		var stalk := Toon.add(visual, Toon.cyl(0.08, 0.1, 0.8, 6), shell.darkened(0.1), Vector3(0.45 * side, 2.55, 1.2))
		stalk.rotation_degrees.x = 20
		Toon.add(visual, Toon.sphere(0.2, 10, 6), Color(0.08, 0.08, 0.1), Vector3(0.45 * side, 2.95, 1.35))
		Toon.add(visual, Toon.sphere(0.07, 6, 4), Color(1, 1, 1), Vector3(0.5 * side, 3.02, 1.52), Vector3.ZERO, Vector3.ONE, false)
		var claw := Node3D.new()
		claw.position = Vector3(1.7 * side, 1.4, 1.3)
		visual.add_child(claw)
		Toon.add(claw, Toon.cyl(0.25, 0.3, 1.2, 8), shell, Vector3(0, 0, 0.4), Vector3(80, 0, 0))
		Toon.add(claw, Toon.sphere(0.6, 12, 6), shell.lightened(0.1), Vector3(0, 0.1, 1.2), Vector3.ZERO, Vector3(0.9, 0.7, 1.2))
		Toon.add(claw, Toon.box(Vector3(0.3, 0.25, 0.9)), shell.darkened(0.15), Vector3(0.15 * side, -0.25, 1.8), Vector3(-15, 0, 0))
		claws.append(claw)
		for k in 3:
			var leg := Node3D.new()
			leg.position = Vector3(1.6 * side, 1.0, -0.6 + k * 0.6)
			visual.add_child(leg)
			Toon.add(leg, Toon.cyl(0.1, 0.14, 1.4, 6), shell.darkened(0.2), Vector3(0.45 * side, -0.45, 0), Vector3(0, 0, -50 * side))
			legs.append(leg)
	var spots := [Vector3(-0.9, 2.25, -0.2), Vector3(0.9, 2.25, -0.2), Vector3(0, 2.45, -0.8)]
	for sp in spots:
		var plate := Node3D.new()
		plate.position = sp
		visual.add_child(plate)
		var bc := Color(0.86, 0.84, 0.76)
		Toon.add(plate, Toon.cyl(0.55, 0.75, 0.35, 9), bc.darkened(0.1), Vector3.ZERO)
		for k in 5:
			var a := k * TAU / 5.0
			Toon.add(plate, Toon.cyl(0.1, 0.2, 0.4, 6), bc, Vector3(cos(a) * 0.42, 0.3, sin(a) * 0.42))
		Toon.add(plate, Toon.cyl(0.12, 0.25, 0.5, 6), bc.lightened(0.05), Vector3(0, 0.35, 0))
		var ring := Toon.add(plate, Toon.torus(0.22, 0.34), Color(0.95, 0.75, 0.3), Vector3(0, 0.75, 0), Vector3(90, 0, 0))
		ring.material_override = Toon.mat(Color(0.95, 0.75, 0.3), false)
		plate_nodes.append(plate)
	stars = Node3D.new()
	stars.position = Vector3(0, 3.6, 0.6)
	for k in 4:
		var a := k * TAU / 4.0
		var s := Toon.add(stars, Toon.sphere(0.16, 6, 4), Color(1, 0.9, 0.3), Vector3(cos(a) * 0.8, 0, sin(a) * 0.8), Vector3.ZERO, Vector3.ONE, false)
		s.material_override = Toon.unshaded(Color(1, 0.9, 0.3))
	stars.visible = false
	visual.add_child(stars)


func _part(mesh: Mesh, color: Color, pos: Vector3, rot: Vector3, scl: Vector3) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	var m: ShaderMaterial = Toon.mat_unique(color, true, 0.03)
	mi.material_override = m
	mi.position = pos
	mi.rotation_degrees = rot
	mi.scale = scl
	visual.add_child(mi)
	mats.append(m)


func counter_window() -> bool:
	return not dead and mode == "windup"


func counter_hit(_dir: Vector3, dmg: int) -> void:
	if plates == 0:
		hit(_dir, dmg)
	else:
		main.play_sfx("clang")
		_reel(facing)


func can_grapple() -> bool:
	return not dead and (mode == "recoil" or plates == 0)


func grapple_point() -> Vector3:
	if plates > 0:
		return plate_nodes[plates - 1].global_position + Vector3.UP * 0.75
	return global_position + Vector3.UP * 2.0


func on_grappled() -> void:
	if dead:
		return
	if plates > 0:
		plates -= 1
		var plate: Node3D = plate_nodes[plates]
		var from := plate.global_position
		plate.reparent(main)
		plate.global_position = from
		var to_p: Vector3 = main.player.global_position - from
		to_p.y = 0.0
		var land: Vector3 = from + to_p * 0.6
		land.y = global_position.y + 0.2
		var tw := plate.create_tween()
		tw.tween_property(plate, "global_position", land + Vector3.UP * 2.0, 0.25)
		tw.tween_property(plate, "global_position", land, 0.25)
		tw.tween_interval(1.5)
		tw.tween_property(plate, "scale", Vector3.ONE * 0.01, 0.4)
		tw.tween_callback(plate.queue_free)
		main.play_sfx("clang")
		main.spawn_burst(from, Color(0.9, 0.9, 0.8), 20, 0.15)
		main.hud.show_message("Plate torn off! Strike while it reels!" if plates > 0 else "Its last plate is gone! Now it's furious!", 2.0)
		_daze(3.2)
	else:
		_daze(1.6)


func _reel(push_dir: Vector3) -> void:
	mode = "recoil"
	timer = 1.7
	velocity = -push_dir.normalized() * 7.0 * Vector3(1, 0, 1)
	for pl in plate_nodes.slice(0, plates):
		var tw: Tween = pl.create_tween()
		tw.tween_property(pl, "scale", Vector3.ONE * 1.25, 0.12)
		tw.tween_property(pl, "scale", Vector3.ONE, 0.2)


func _daze(time: float) -> void:
	daze_dmg = 0
	mode = "dazed"
	timer = time
	stars.visible = true
	velocity = Vector3.ZERO
	main.shake_camera(0.25)


func hit(dir: Vector3, dmg: int) -> void:
	if dead or hurt > 0.15:
		return
	var soft := mode == "dazed" or plates == 0
	if not soft:
		if dmg >= 3 and mode != "recoil":
			_reel(-dir)
			main.play_sfx("hit")
			hurt = 0.3
			return
		main.play_sfx("clang")
		main.spawn_burst(global_position + Vector3.UP * 2.2, Color(1, 0.95, 0.6), 8, 0.1)
		hurt = 0.2
		if not main.get_meta("barnacle_hint", false):
			main.set_meta("barnacle_hint", true)
			main.hud.show_message("The barnacles turn your blade! Shield its claw snap, then hook a plate (X) while it reels.", 3.5)
		return
	health -= dmg
	hurt = 0.3
	main.play_sfx("hit")
	main.spawn_burst(global_position + Vector3.UP * 1.5, Color(1, 0.95, 0.5), 14, 0.15)
	if health <= 0:
		_die()
		return
	if mode == "dazed" and plates > 0:
		daze_dmg += dmg
		if daze_dmg >= DAZE_CAP:
			mode = "shake"
			timer = 0.6
			stars.visible = false
			visual.rotation.z = 0.0
			velocity = -facing * 9.0
			main.play_sfx("roar")
			main.spawn_burst(global_position + Vector3.UP * 2.0, Color(0.9, 0.9, 0.8), 16, 0.15)


func _die() -> void:
	dead = true
	remove_from_group("hittable")
	remove_from_group("enemies")
	remove_from_group("grapple_targets")
	main.play_sfx("boom")
	main.shake_camera(0.6)
	main.spawn_burst(global_position + Vector3.UP * 1.5, Color(0.95, 0.5, 0.35), 50, 0.3)
	var tw := create_tween()
	tw.tween_property(visual, "scale", Vector3(1.3, 0.05, 1.3), 0.7)
	tw.tween_callback(queue_free)


func _spit_fan(to_p: Vector3) -> void:
	for k in 3:
		var dir := to_p.rotated(Vector3.UP, (k - 1) * 0.35)
		var f := FoamScript.new()
		f.main = main
		f.shooter = self
		var dist := dir.length()
		var flight := clampf(dist / 12.0, 0.5, 1.2)
		f.velocity = dir / flight + Vector3.UP * (14.0 * flight * 0.5)
		main.add_child(f)
		f.global_position = global_position + Vector3.UP * 2.2 + facing * 1.4
	main.play_sfx("pop")


func _physics_process(delta: float) -> void:
	if dead:
		return
	t += delta
	hurt = maxf(hurt - delta, 0.0)
	timer -= delta
	var p: Node3D = main.player
	var to_p: Vector3 = p.global_position - global_position
	to_p.y = 0.0
	var dist := to_p.length()
	var fury := 1.35 if plates == 0 else 1.0
	velocity.y -= 24.0 * delta
	var want := Vector3.ZERO
	match mode:
		"walk":
			if dist > 0.5:
				facing = facing.slerp(to_p.normalized(), clampf(3.0 * fury * delta, 0.0, 1.0)).normalized()
			if dist > 3.6:
				want = facing * 3.2 * fury
			spit_timer -= delta
			if dist < 4.6 and timer <= 0.0:
				mode = "windup"
				timer = 0.7 / fury
			elif spit_timer <= 0.0 and dist > 6.0:
				spit_timer = randf_range(4.0, 5.5) / fury
				_spit_fan(to_p)
		"windup":
			if dist > 0.5:
				facing = facing.slerp(to_p.normalized(), clampf(6.0 * delta, 0.0, 1.0)).normalized()
			for c in claws:
				c.rotation.x = lerpf(c.rotation.x, -0.9, clampf(10.0 * delta, 0.0, 1.0))
			if timer <= 0.0:
				mode = "snap"
				timer = 0.3
				snap_dir = facing
				snap_hit = false
				main.play_sfx("swing")
		"snap":
			want = snap_dir * 13.0
			for c in claws:
				c.rotation.x = lerpf(c.rotation.x, 0.5, clampf(20.0 * delta, 0.0, 1.0))
			if not snap_hit and dist < 3.6 and facing.dot(to_p.normalized()) > 0.3 and not p.in_boat:
				snap_hit = true
				var blocked: bool = p.take_damage(2, snap_dir)
				if blocked:
					_reel(snap_dir)
					main.play_sfx("clang")
					main.shake_camera(0.2)
			if timer <= 0.0:
				mode = "walk"
				timer = randf_range(0.8, 1.4) / fury
		"recoil", "shake":
			want = Vector3.ZERO
			if mode == "recoil":
				visual.rotation.x = -0.25
			if timer <= 0.0:
				mode = "walk"
				timer = 0.6
				visual.rotation.x = 0.0
		"dazed":
			visual.rotation.z = sin(t * 9.0) * 0.08
			stars.rotation.y += delta * 6.0
			if timer <= 0.0:
				mode = "walk"
				timer = 0.8
				stars.visible = false
				visual.rotation.z = 0.0
	var from_home := global_position - home
	from_home.y = 0.0
	if from_home.length() > home_radius and mode != "snap":
		want += -from_home.normalized() * 3.0
	if mode == "recoil" or mode == "shake":
		velocity.x = move_toward(velocity.x, 0.0, 14.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 14.0 * delta)
	else:
		velocity.x = move_toward(velocity.x, want.x, 30.0 * delta)
		velocity.z = move_toward(velocity.z, want.z, 30.0 * delta)
	move_and_slide()
	visual.rotation.y = atan2(facing.x, facing.z)
	var walking := Vector2(velocity.x, velocity.z).length() > 0.5
	for i in legs.size():
		legs[i].rotation.x = sin(t * 14.0 + i * 1.1) * 0.4 if walking else 0.0
	if mode == "walk" or mode == "dazed" or mode == "recoil" or mode == "shake":
		for c in claws:
			c.rotation.x = lerpf(c.rotation.x, sin(t * 3.0) * 0.12, clampf(6.0 * delta, 0.0, 1.0))
	for m in mats:
		m.set_shader_parameter("flash", Color(1, 1, 1, clampf(hurt * 3.0, 0.0, 1.0)))
