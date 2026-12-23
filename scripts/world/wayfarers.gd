class_name Wayfarers
extends RefCounted
## The Wayfarers' camp on Meridian: everything here can be packed on a wagon in an hour. Rugs round the fire, three bow-top
## wagons, washing, pots, bundles, and lanterns strung from tent to tent. Places are metres from the fire.

static func _at(x: float, z: float, lift := 0.0) -> Vector3:
	return Twilight.point(Twilight.CAMP.x + x, Twilight.CAMP.y + z, lift)

static func _free(x: float, z: float, r := 2.6) -> bool:
	return Twilight.path_distance(Twilight.CAMP + Vector2(x, z)) > r

static func fire(ring: Node3D) -> void:
	Models.place(ring, "props/prop_campfire", Vector3(0, 0.05, 0), 0.0, 2.1)
	var m := CPUParticles3D.new()
	m.amount = 26
	m.lifetime = 0.9
	m.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	m.emission_sphere_radius = 0.42
	m.direction = Vector3.UP
	m.spread = 10.0
	m.gravity = Vector3(0, 1.6, 0)
	m.initial_velocity_min = 1.3
	m.initial_velocity_max = 2.4
	m.scale_amount_min = 0.7
	m.scale_amount_max = 1.5
	var fade := Curve.new()
	fade.add_point(Vector2(0, 0.7))
	fade.add_point(Vector2(0.3, 1.0))
	fade.add_point(Vector2(1, 0.0))
	m.scale_amount_curve = fade
	var g := Gradient.new()
	g.set_color(0, Color(1.0, 0.86, 0.45, 0.95))
	g.set_color(1, Color(1.0, 0.25, 0.06, 0.0))
	m.color_ramp = g
	var q := QuadMesh.new()
	q.size = Vector2(0.85, 0.95)
	m.mesh = q
	m.material_override = FX.sprite("glow", Color(1.0, 0.62, 0.25), 1.8)
	m.position.y = 0.6
	ring.add_child(m)

static func dress(w: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5150
	# Rugs, in a ring, with a gap for whoever is telling the story and another where the lantern pole stands
	var hues := [Color(0.62, 0.24, 0.26), Color(0.24, 0.4, 0.5), Color(0.72, 0.5, 0.24), Color(0.44, 0.3, 0.52), Color(0.32, 0.46, 0.34)]
	for k in 7:
		if k == 2:
			continue
		var a := deg_to_rad(38.0 + k * 45.0)
		var p := _at(sin(a) * 4.4, cos(a) * 4.4, 0.05)
		var yaw := Vector3(0, rad_to_deg(a), 0)
		var c: Color = hues[k % 5]
		Build.box(w, Vector3(2.5, 0.05, 1.7), Build.mat(c, 0.95, 0.0, 0.0, "quilt"), p, yaw)
		Build.box(w, Vector3(2.7, 0.03, 1.9), Build.mat(c.darkened(0.35), 0.95, 0.0, 0.0, "cloth"), p - Vector3.UP * 0.01, yaw)
		if k % 2 == 0:
			for e in [-0.6, 0.55]:
				Build.sphere(w, 0.36, Build.mat(hues[(k + 2) % 5], 0.95, 0.0, 0.0, "quilt"),
					p + Basis(Vector3.UP, a) * Vector3(e, 0.16, 0.35), Vector3(1.1, 0.5, 0.8), 12)
	for g in [[-9.6, 16.4, 150.0, Color(0.62, 0.22, 0.2)], [8.6, -17.8, 330.0, Color(0.2, 0.42, 0.46)],
			[-25.0, -13.6, 70.0, Color(0.36, 0.44, 0.26)], [25.6, 11.8, 245.0, Color(0.5, 0.3, 0.5)]]:
		if _free(g[0], g[1], 3.4):
			Structures.stand(w, "outlands/bow_wagon", _at(g[0], g[1]), Vector3(3.0, 3.6, 5.2), 1.0,
				{"paint_red": g[3], "canvas_sail": Color(0.9, 0.84, 0.7)}, g[2])
	for t in [["dress/cart", -7.0, -19.0, 20.0, 1.2, Vector3(1.9, 1.4, 3.0)],
		["dress/cart", 21.0, -6.6, 250.0, 1.2, Vector3(1.9, 1.4, 3.0)], ["dress/cart", -24.6, 17.6, 110.0, 1.2, Vector3(1.9, 1.4, 3.0)],
		["dress/pots", -12.6, 12.8, 40.0, 1.1, Vector3.ZERO], ["dress/pots", 11.4, -14.6, 200.0, 1.1, Vector3.ZERO],
		["dress/pots", 7.6, 11.0, 320.0, 1.0, Vector3.ZERO],
		["props/prop_barrel", -16.4, 14.6, 0.0, 0.95, Vector3(0.85, 1.1, 0.85)],
		["props/prop_crate_wood", 19.0, -15.0, 30.0, 0.9, Vector3(1.2, 1.1, 1.2)],
		["props/prop_crate_wood", 20.2, -14.0, 70.0, 0.75, Vector3(1.0, 0.9, 1.0)],
		["dress/hay_bale", -21.0, -8.4, 20.0, 1.0, Vector3(1.6, 1.1, 1.6)],
		["dress/log_pile", 5.4, -8.8, 110.0, 0.9, Vector3(2.0, 1.1, 1.3)],
		["props/prop_stall", 9.8, -11.8, 316.0, 1.0, Vector3(3.6, 2.6, 1.8)], ["dress/telescope", -8.4, -9.4, 200.0, 1.1, Vector3.ZERO]]:
		if not _free(t[1], t[2]):
			continue
		if t[5] == Vector3.ZERO:
			Models.place(w, t[0], _at(t[1], t[2]), t[3], t[4])
		else:
			Structures.stand(w, t[0], _at(t[1], t[2]), t[5], t[4], {}, t[3])
	for f in [[-15.4, 2.6, 100.0], [17.4, 8.8, 70.0], [4.4, 18.4, 15.0]]:
		if _free(f[0], f[1]):
			Models.place(w, "dress/flag_line", _at(f[0], f[1]), f[2], 1.1)
	# Lanterns from the pole by the fire to every tent
	for r in [[-14.0, -14.0, 6.6], [16.0, -10.0, 5.8], [-20.0, 10.0, 6.2], [16.0, 15.0, 4.8], [-2.0, 22.0, 4.8], [-24.0, -2.0, 4.8]]:
		for l in Homeland.lantern_string(w, _at(3.2, -3.2, 7.8), _at(r[0], r[1], r[2]), 8):
			(l as MeshInstance3D).visibility_range_end = 85.0
