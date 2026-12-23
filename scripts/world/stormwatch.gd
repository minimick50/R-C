class_name Stormwatch
extends RefCounted
## The storm station on Vesper: the keeper's tower with its turning lamp, gratings between the doors, wind turbines, weather
## balloons on their cables, a dish, and a rope round the edge for people without a glider. And, across the canyon, what the
## Gale Syndicate has dragged up on to Corsair Rock.

const WALKS := [
	[Vector2(-105.6, 104.4), Vector2(-100.0, 105.6)], [Vector2(-107.6, 104.0), Vector2(-116.4, 101.0)],
	[Vector2(-103.8, 107.4), Vector2(-101.4, 128.4)], [Vector2(-104.6, 130.6), Vector2(-109.8, 133.6)],
	[Vector2(-103.0, 127.0), Vector2(-125.6, 124.6)],
]

static func _p(x: float, z: float, lift := 0.0) -> Vector3:
	return Stormfront.point(x, z, lift)

static func bare(p: Vector2) -> float:
	var best := Stormfront.path_distance(p)
	for l in WALKS:
		var ab: Vector2 = l[1] - l[0]
		best = minf(best, maxf(0.0, p.distance_to(l[0] + ab * clampf((p - l[0]).dot(ab) / ab.length_squared(), 0.0, 1.0)) - 0.9))
	return best

static func dress(w: Node3D) -> void:
	# The tower, its door towards the station
	var at := _p(-120.6, 98.4, -0.1)
	var body := StaticBody3D.new()
	w.add_child(body)
	body.global_position = at
	body.rotation.y = atan2(-107.0 + 120.6, 105.0 - 98.4)
	var tower := Models.place(body, "outlands/storm_tower", Vector3.ZERO, 0.0, 1.0,
		{"glyph_stone": Color(0.46, 0.44, 0.46), "planks_wood": Color(0.42, 0.33, 0.26), "copper_dome": Color(0.32, 0.55, 0.5),
		"glow_warm": Color(1.0, 0.8, 0.45), "glow_warm:energy": 2.6})
	Build.collider_cyl(body, 3.9, 14.0, Vector3(0, 7.0, 0))
	Turning.on(tower.find_child("cups", true, false) as Node3D, Vector3.UP, 5.0, 0.6)
	Build.light(body, Vector3(0, 15.6, 0), Color(1.0, 0.82, 0.5), 3.0, 22.0)
	Build.light(body, Vector3(0, 3.4, 4.6), Color(1.0, 0.75, 0.45), 1.6, 8.0)
	# The lamp: two long beams going round in the rain
	var lamp := Node3D.new()
	body.add_child(lamp)
	lamp.position.y = 15.5
	var air := ShaderMaterial.new()
	air.shader = preload("res://shaders/column.gdshader")
	air.set_shader_parameter("height", 80.0)
	air.set_shader_parameter("tint", Color(1.0, 0.84, 0.52))
	air.set_shader_parameter("strength", 0.42)
	var cone := CylinderMesh.new()
	cone.bottom_radius = 0.7
	cone.top_radius = 5.0
	cone.height = 80.0
	cone.radial_segments = 32
	cone.rings = 1
	cone.cap_top = false
	cone.cap_bottom = false
	cone.material = air
	for k in 2:
		var beam := MeshInstance3D.new()
		beam.mesh = cone
		beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		beam.rotation_degrees.x = 90.0 if k == 0 else -90.0
		beam.position.z = 41.6 if k == 0 else -41.6
		lamp.add_child(beam)
	Turning.on(lamp, Vector3.UP, 0.55)
	# Gratings, so that nobody has to cross wet rock in the dark
	var steel := Build.mat(Color(0.42, 0.44, 0.48), 0.45, 0.7, 0.0, "grate")
	var edge := Build.mat(Color(0.95, 0.55, 0.18), 0.6)
	for l in WALKS:
		var a := _p(l[0].x, l[0].y, 0.09)
		var b := _p(l[1].x, l[1].y, 0.09)
		var d := b - a
		var yaw := Vector3(rad_to_deg(-atan2(d.y, Vector2(d.x, d.z).length())), rad_to_deg(atan2(d.x, d.z)), 0)
		Build.box(w, Vector3(1.9, 0.12, d.length()), steel, (a + b) * 0.5, yaw)
		var side := d.cross(Vector3.UP).normalized() * 0.95
		for e in [-1.0, 1.0]:
			Build.box(w, Vector3(0.08, 0.17, d.length()), edge, (a + b) * 0.5 + side * float(e), yaw)
	for t in [[-140.0, 113.0, 0.42, 40.0], [-129.6, 142.4, 0.46, 200.0], [-96.6, 97.6, 0.38, 120.0]]:
		var tb := Structures.stand(w, "outlands/turbine", _p(t[0], t[1], -0.2), Vector3(1.4, 8.0, 1.4), t[2], {"plates_steel": Color(0.62, 0.64, 0.68)}, t[3])
		Turning.on(tb.find_child("rotor", true, false) as Node3D, Vector3.BACK, 2.6, 0.5)
	# Balloons on their cables
	Timber._shapes()
	for b in [[-137.0, 122.0, 19.0, Color(0.95, 0.5, 0.25)], [-116.0, 143.0, 23.0, Color(0.92, 0.92, 0.95)]]:
		var foot := _p(b[0], b[1])
		var top := foot + Vector3(1.6, b[2], -1.0)
		Structures.stand(w, "dress/cable_reel", foot, Vector3(1.2, 1.2, 1.2), 0.9, {}, 30.0)
		Timber._batch(w, Timber._stick, [Timber._between(foot + Vector3.UP * 0.6, top, 0.04)], Build.mat(Color(0.2, 0.2, 0.22), 0.7))
		Build.sphere(w, 1.7, Build.mat(b[3], 0.55), top + Vector3.UP * 1.7, Vector3(1, 1.12, 1), 20)
		Build.box(w, Vector3(0.5, 0.4, 0.5), Structures.m_metal(), top - Vector3.UP * 0.3)
		Build.sphere(w, 0.12, Build.glow(Color(1.0, 0.3, 0.25), 4.0), top - Vector3.UP * 0.6, Vector3.ONE, 8)
	for g in [["dress/sat_dish", -101.4, 99.4, 150.0, 1.4, Vector3(1.8, 2.8, 1.8)],
		["dress/antenna", -132.6, 108.6, 0.0, 1.2, Vector3(1.0, 4.4, 1.0)],
		["dress/generator", -124.0, 109.6, 200.0, 1.2, Vector3(2.0, 1.4, 1.2)],
		["dress/barrier", -96.8, 110.6, 100.0, 1.0, Vector3(2.0, 1.0, 0.8)],
		["dress/terminal", -106.8, 134.0, 200.0, 1.0, Vector3(0.7, 1.4, 0.7)],
		["props/prop_barrel", -104.8, 113.0, 0.0, 1.0, Vector3(0.9, 1.2, 0.9)],
		["props/prop_barrel", -105.6, 114.0, 40.0, 1.0, Vector3(0.9, 1.2, 0.9)],
		["props/prop_crate", -124.6, 104.6, 20.0, 0.9, Vector3(1.3, 1.1, 1.3)],
		["props/prop_crate", -95.0, 121.6, 50.0, 0.9, Vector3(1.3, 1.1, 1.3)],
		["props/prop_container", -139.6, 105.0, 20.0, 0.9, Vector3(2.2, 2.0, 4.6)],
		["dress/pipe_stack", -119.0, 108.6, 100.0, 0.9, Vector3(2.3, 1.3, 3.2)]]:
		Structures.stand(w, g[0], _p(g[1], g[2]), g[5], g[4], {}, g[3])
	_rope(w, Stormfront.STORMWATCH, 27.4, [atan2(56.0, -40.0)])

## Posts and a rope round the edge of a rock, left open where the ways in are. It stops nobody; it is there to be seen.
static func _rope(w: Node3D, c: Vector2, r: float, gaps: Array) -> void:
	var posts := []
	var rope := []
	var last := Vector3.ZERO
	for i in 45:
		var a := i * TAU / 44.0
		var p := _p(c.x + sin(a) * r, c.y + cos(a) * r)
		var open := p.y < Stormfront.top_at(c) - 0.8
		for g in gaps:
			open = open or absf(angle_difference(a, g)) < 0.24
		if open:
			last = Vector3.ZERO
			continue
		if i < 44:
			posts.append(Timber._between(p - Vector3.UP * 0.2, p + Vector3.UP * 1.05, 0.12))
		if last != Vector3.ZERO:
			var m := (last + p) * 0.5 + Vector3.UP * 0.78
			rope.append(Timber._between(last + Vector3.UP * 0.95, m, 0.05))
			rope.append(Timber._between(m, p + Vector3.UP * 0.95, 0.05))
		last = p
	Timber._batch(w, Timber._stick, posts, Build.mat(Color(0.95, 0.55, 0.18), 0.7))
	Timber._batch(w, Timber._stick, rope, Build.mat(Color(0.75, 0.7, 0.6), 0.9), 110.0)

## Corsair Rock: guns, freight, tents and a crane, all of it stolen.
static func corsair(w: Node3D) -> void:
	var c := Stormfront.CORSAIR
	var red := {"paint_krell": Color(0.72, 0.2, 0.2), "plates_steel": Color(0.3, 0.32, 0.36)}
	for g in [["krell/flak", 6.0, 19.0, 200.0, 1.0, Vector3(3.0, 3.0, 3.0)], ["krell/flak", 8.0, -19.6, 330.0, 1.0, Vector3(3.0, 3.0, 3.0)],
		["krell/gantry", 15.4, -13.4, 60.0, 0.82, Vector3(3.2, 11.0, 3.2)], ["krell/tank", -19.6, -3.0, 60.0, 0.55, Vector3(3.6, 4.4, 3.6)],
		["krell/yard_wall", -14.6, -18.0, 40.0, 0.8, Vector3(5.4, 3.8, 1.4)],
		["krell/yard_wall", -7.8, 21.4, 340.0, 0.8, Vector3(5.4, 3.8, 1.4)],
		["props/prop_container", 0.6, -20.4, 80.0, 1.0, Vector3(2.4, 2.2, 5.0)],
		["props/prop_container", 3.6, 14.4, 20.0, 1.0, Vector3(2.4, 2.2, 5.0)],
		["dress/generator", -4.4, -14.0, 30.0, 1.2, Vector3(2.0, 1.4, 1.2)],
		["props/prop_barrel", -1.8, 7.4, 0.0, 1.0, Vector3(0.9, 1.2, 0.9)],
		["props/prop_barrel", -2.8, 8.2, 60.0, 1.0, Vector3(0.9, 1.2, 0.9)]]:
		if (c + Vector2(g[1], g[2])).distance_to(Stormfront.DOCK) < 6.0:
			continue
		var pal: Dictionary = red if String(g[0]).begins_with("krell") else {"paint_body": Color(0.5, 0.2, 0.22)}
		var n := Structures.stand(w, g[0], _p(c.x + g[1], c.y + g[2], -0.1), g[5], g[4], pal, g[3])
		if g[0] == "krell/gantry":
			Models.place(n.find_child("load", true, false) as Node3D, "parcel_stack", Vector3(0, -7.2, 0), 0.0, 0.9)
	for t in [[-19.0, 14.0, 130.0], [-14.6, 17.6, 170.0]]:
		if Stormfront.path_distance(c + Vector2(t[0], t[1])) > 4.0:
			Structures.stand(w, "props/prop_tent", _p(c.x + t[0], c.y + t[1]), Vector3(2.8, 1.8, 3.2), 1.1, {"canvas_main": Color(0.5, 0.16, 0.18)}, t[2])
	var f := _p(c.x - 6.2, c.y + 4.4)
	Models.place(w, "props/prop_campfire", f, 0.0, 1.1)
	Build.light(w, f + Vector3.UP * 1.3, Color(1.0, 0.55, 0.22), 2.4, 12.0)
	# Their flag, on a pole that can be seen from Stormwatch
	var pole := _p(c.x - 1.0, c.y - 4.0)
	Build.cyl(w, 0.14, 13.0, Structures.m_wood_dark(), pole + Vector3.UP * 6.5, Vector3.ZERO, 0.08, 8)
	Build.box(w, Vector3(3.4, 2.1, 0.06), Build.mat(Color(0.62, 0.12, 0.15), 0.9, 0.0, 0.0, "cloth"), pole + Vector3(1.8, 11.6, 0))
	for e in [-0.32, 0.32]:
		Build.box(w, Vector3(1.5, 0.22, 0.09), Build.mat(Color(0.94, 0.9, 0.82), 0.9), pole + Vector3(1.8, 11.6 + e * 0.2, 0), Vector3(0, 0, 90.0 * e + 0.0))
	Build.sphere(w, 0.36, Build.mat(Color(0.94, 0.9, 0.82), 0.9), pole + Vector3(1.8, 11.85, 0), Vector3(1, 1, 0.2), 12)
