extends "res://scripts/enemy.gd"
## The Squall King: final boss of Storm Isle.
## Hops after you, does big leaps that send out a shockwave (jump over it!),
## and calls in little bogtoads when hurt.

var max_hp := 30
var leap_timer := 4.0
var leaping := false
var summoned := 0
var shock: MeshInstance3D
var shock_r := -1.0
var shock_center := Vector3.ZERO
var shock_hit := false
var active := false
var strike_timer := 2.0
var strikes: Array = []
var phase2 := false


func _ready() -> void:
	super._ready()
	max_hp = health
	# A jagged iron crown set with a storm stone, and a cloak of thundercloud.
	var iron := Color(0.22, 0.23, 0.26)
	Toon.add(visual, Toon.cyl(0.3, 0.34, 0.14, 8), iron, Vector3(0, 0.96, 0.05))
	for i in 7:
		var a := i * TAU / 7.0
		Toon.add(visual, Toon.cyl(0.0, 0.06, 0.18 + (i % 2) * 0.14, 4), iron, Vector3(cos(a) * 0.29, 1.1 + (i % 2) * 0.07, sin(a) * 0.29 + 0.05), Vector3(cos(a) * 12, 0, -sin(a) * 12))
	var gem := Toon.add(visual, Toon.sphere(0.08, 6, 3), Color(0.6, 1.0, 0.95), Vector3(0, 0.98, -0.27), Vector3.ZERO, Vector3.ONE, false)
	gem.material_override = Toon.unshaded(Color(0.6, 1.0, 0.95))
	var cloak := CPUParticles3D.new()
	cloak.amount = 28
	cloak.lifetime = 2.2
	cloak.preprocess = 2.0
	cloak.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	cloak.emission_sphere_radius = 0.7
	cloak.position = Vector3(0, 0.6, 0.2)
	cloak.gravity = Vector3(0, 0.25, 0)
	cloak.initial_velocity_min = 0.05
	cloak.initial_velocity_max = 0.25
	cloak.scale_amount_min = 0.6
	cloak.scale_amount_max = 1.2
	var cq := QuadMesh.new()
	cq.size = Vector2(0.9, 0.9)
	cq.material = Toon.soft(Color(0.18, 0.19, 0.26, 0.55))
	cloak.mesh = cq
	visual.add_child(cloak)
	var sparks := CPUParticles3D.new()
	sparks.amount = 8
	sparks.lifetime = 0.25
	sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	sparks.emission_sphere_radius = 0.8
	sparks.position = Vector3(0, 0.7, 0)
	sparks.gravity = Vector3.ZERO
	sparks.initial_velocity_max = 1.5
	var sq := QuadMesh.new()
	sq.size = Vector2(0.12, 0.12)
	sq.material = Toon.soft(Color(0.75, 1.0, 1.0, 1.0))
	sparks.mesh = sq
	visual.add_child(sparks)

	shock = MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.92
	tm.outer_radius = 1.0
	tm.rings = 48
	shock.mesh = tm
	shock.material_override = Toon.unshaded(Color(0.75, 0.9, 1.0, 0.8), true)
	shock.visible = false
	shock.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	main.add_child.call_deferred(shock)


func _physics_process(delta: float) -> void:
	_update_shock(delta)
	_update_strikes(delta)
	if dead:
		return
	hurt_timer = maxf(hurt_timer - delta, 0.0)
	velocity.y -= 30.0 * delta
	var to_p: Vector3 = player.global_position - global_position
	to_p.y = 0.0
	var p_home: Vector3 = player.global_position - home
	p_home.y = 0.0
	var was_active := active
	active = p_home.length() < home_radius + 2.0 and not player.in_boat and player.health > 0 and main.state == "play"
	if active or was_active:
		main.hud.set_boss("The Squall King" if active else "", float(health) / max_hp)
	if active and not main.boss_intro_done:
		main.boss_intro_done = true
		main.hud.show_message("The Squall King rises!\nJump over his shockwaves, strike when he lands!", 4.0)
		main.shake_camera(0.6)
		main.play_sfx("thunder")
		leap_timer = 3.0

	if is_on_floor():
		if leaping:
			leaping = false
			_land()
		velocity.x = move_toward(velocity.x, 0.0, 30.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 30.0 * delta)
		hop_timer -= delta
		leap_timer -= delta
		if active and hurt_timer <= 0.0:
			face_dir = to_p.normalized()
			if leap_timer <= 0.0:
				var flight := 2.0 * 16.0 / 30.0
				velocity = to_p.normalized() * minf(to_p.length() / flight, 14.0) + Vector3.UP * 16.0
				leaping = true
				leap_timer = randf_range(4.5, 6.5) if health > max_hp / 2 else randf_range(3.0, 4.5)
				main.play_sfx("wind")
			elif hop_timer <= 0.0:
				velocity = to_p.normalized() * 5.0 + Vector3.UP * 7.0
				hop_timer = 0.7
	move_and_slide()

	var off := global_position - home
	off.y = 0.0
	if off.length() > home_radius:
		var n := off.normalized()
		var outward := velocity.dot(n)
		if outward > 0.0:
			velocity -= n * outward * 1.5

	visual.rotation.y = lerp_angle(visual.rotation.y, atan2(-face_dir.x, -face_dir.z), clampf(6.0 * delta, 0.0, 1.0))
	var s := clampf(velocity.y * 0.025, -0.25, 0.3)
	if is_on_floor():
		s = -0.1 + sin(Time.get_ticks_msec() * 0.006) * 0.05
	visual.scale = Vector3(1.0 - s * 0.6, 1.0 + s, 1.0 - s * 0.6) * size
	mat.set_shader_parameter("flash", Color(1, 1, 1, clampf(hurt_timer * 3.0, 0.0, 1.0)))

	var dist: Vector3 = player.global_position - global_position
	if active and Vector2(dist.x, dist.z).length() < 0.62 * size + 0.4 and dist.y > -0.5 and dist.y < 1.4 * size:
		player.take_damage(damage, to_p)

	# Phase two: lightning from the storm above.
	if active and health <= max_hp / 2:
		if not phase2:
			phase2 = true
			main.hud.show_message("The Squall King calls down the storm!\nMove out of the glowing circles!", 3.5)
			main.play_sfx("thunder")
			strike_timer = 2.5
		strike_timer -= delta
		if strike_timer <= 0.0:
			strike_timer = randf_range(2.6, 3.6)
			_call_strikes()

	# Call for help when hurt.
	if summoned == 0 and health <= max_hp * 2 / 3:
		summoned = 1
		_summon(2)
	elif summoned == 1 and health <= max_hp / 3:
		summoned = 2
		_summon(3)


func _land() -> void:
	shock_center = global_position + Vector3.UP * 0.15
	shock_r = 1.0
	shock_hit = false
	shock.visible = true
	main.spawn_burst(global_position + Vector3.UP * 0.3, Color(0.75, 0.9, 1.0), 30, 0.3)
	main.play_sfx("hit")
	main.shake_camera(0.5)


func _update_shock(delta: float) -> void:
	if shock_r < 0.0:
		return
	shock_r += 13.0 * delta
	shock.global_position = shock_center
	shock.scale = Vector3(shock_r, 2.0, shock_r)
	var d: Vector3 = player.global_position - shock_center
	var flat := Vector2(d.x, d.z).length()
	if not shock_hit and absf(flat - shock_r) < 0.9 and d.y < 0.9 and player.is_on_floor():
		shock_hit = true
		player.take_damage(2, Vector3(d.x, 0, d.z).normalized(), true)
	if shock_r > home_radius + 3.0:
		shock_r = -1.0
		shock.visible = false


func _call_strikes() -> void:
	var spots: Array = [Vector3(player.global_position.x, home.y + 1.85, player.global_position.z)]
	for i in 2:
		var a := randf() * TAU
		var r := randf_range(2.0, home_radius - 1.0)
		spots.append(home + Vector3(cos(a) * r, 1.85, sin(a) * r))
	for sp in spots:
		var mark := MeshInstance3D.new()
		mark.mesh = Toon.cyl(1.8, 1.8, 0.05, 24)
		var mm := Toon.unshaded(Color(1.0, 0.85, 0.3, 0.0), true)
		mm.disable_fog = true
		mark.material_override = mm
		mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		main.add_child(mark)
		mark.global_position = sp + Vector3.UP * 0.08
		strikes.append({"pos": sp, "t": 1.2, "mark": mark, "mat": mm, "bolt": null})


func _update_strikes(delta: float) -> void:
	for st in strikes.duplicate():
		st.t -= delta
		if st.t > 0.0:
			var k: float = 1.0 - st.t / 1.2
			st.mat.albedo_color.a = 0.25 + 0.45 * k + sin(k * 40.0) * 0.1
			st.mark.scale = Vector3(0.6 + 0.4 * k, 1, 0.6 + 0.4 * k)
		elif st.bolt == null:
			var bolt := MeshInstance3D.new()
			bolt.mesh = Toon.cyl(0.35, 0.5, 40.0, 8)
			var bm := Toon.unshaded(Color(0.85, 0.95, 1.0, 0.95), true)
			bm.disable_fog = true
			bolt.material_override = bm
			bolt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			main.add_child(bolt)
			bolt.global_position = st.pos + Vector3.UP * 20.0
			st.bolt = bolt
			st.mark.queue_free()
			main.spawn_burst(st.pos + Vector3.UP * 0.3, Color(0.85, 0.95, 1.0), 20, 0.2)
			main.play_sfx("thunder")
			main.hud.flash(Color(0.9, 0.95, 1.0, 0.35), 0.2)
			main.shake_camera(0.3)
			var d: Vector3 = player.global_position - st.pos
			if Vector2(d.x, d.z).length() < 1.9 and d.y < 3.0 and not dead:
				player.take_damage(2, Vector3(d.x, 0, d.z).normalized() if Vector2(d.x, d.z).length() > 0.1 else Vector3.FORWARD, true)
		elif st.t < -0.2:
			st.bolt.queue_free()
			strikes.erase(st)


func _summon(count: int) -> void:
	main.hud.show_message("The Squall King calls for help!", 2.5)
	for i in count:
		var a := randf() * TAU
		main.spawn_enemy(home + Vector3(cos(a) * 6.0, 4.0, sin(a) * 6.0), home, home_radius, Color(0.35, 0.35, 0.55), 1.0)


func die(drop: bool) -> void:
	if dead:
		return
	super.die(drop)
	for st in strikes:
		if is_instance_valid(st.mark):
			st.mark.queue_free()
		if st.bolt and is_instance_valid(st.bolt):
			st.bolt.queue_free()
	strikes.clear()
	main.hud.set_boss("", 0.0)
	main.on_boss_defeated()
