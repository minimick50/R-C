extends Frontier
## Vesper, west: Windbreak Canyon. Stacks of rock with the wind roaring between them, and a village that makes kites. With an open
## glider the wind will carry Jax from the top of one stack to the next; every turbine he sets free starts another stream of it.

const PLAN := {
	"title": "Windbreak Canyon", "out": Vector2(-1, 0), "res": 170, "row": 40, "gate": 24.0, "gate_h": [0.4, 3.0], "from": Vector2(-80, 20),
	"base": 2.0, "rough": 5.0, "grain": 0.014,
	"zones": [
		[Vector2(-72, 0), 17.0, 5.0, 14.0],
	],
	"roads": [
		[Vector2(-90, -3), Vector2(-74, -1), Vector2(-48, -6), Vector2(-32, -30), Vector2(-28, -44)],
		[Vector2(-48, -6), Vector2(-20, 12), Vector2(6, 34), Vector2(12, 48)],
		[Vector2(-20, 12), Vector2(20, -4), Vector2(56, -16), Vector2(68, -18)],
		[Vector2(-28, -44), Vector2(6, -44), Vector2(20, -4)],
	],
}
## Stacks: where, how wide the top is, how high it stands
const STACKS := [[Vector2(-72, 26), 7.5, 17.0], [Vector2(-28, -66), 8.5, 26.0], [Vector2(88, -22), 9.5, 38.0], [Vector2(14, 70), 9.0, 31.0],
	[Vector2(38, -78), 5.0, 18.0], [Vector2(56, 42), 5.5, 22.0], [Vector2(24, 18), 4.5, 15.0], [Vector2(-34, 64), 5.0, 20.0]]
const VENTS := [Vector2(-60, 21), Vector2(-24, -50), Vector2(72, -17), Vector2(10, 54)]
const TURBINES := [1, 2, 3]

var turbines: Array = []         # [model, free, speed]
var streams: Array = []
var dragon: Node3D
var _tail: Array = []
var _loop := Curve3D.new()
var _ds := 0.0
var _caught := false

static func shape(a: float, b: float, h: float) -> float:
	var q := Vector2(a, b)
	h = clampf(h, -1.0, 6.0)
	for s in STACKS:
		h = maxf(h, lerpf(s[2], -3.0, smoothstep(s[1], s[1] + 3.4, q.distance_to(s[0]) + sin(q.angle_to_point(s[0]) * 5.0) * 0.5)))
	return h

func bare(a: float, b: float) -> bool:
	for s in STACKS:
		if Vector2(a, b).distance_to(s[0]) < s[1] + 5.0:
			return true
	return false

func top(i: int, lift := 0.0) -> Vector3:
	var q := p.world_at(STACKS[i][0].x, STACKS[i][0].y)
	return Vector3(q.x, float(STACKS[i][2]) + lift, q.y)

func build() -> void:
	_village()
	_stacks()
	_streams()
	_dragon()
	_wilds()
	_people()
	_foes()

func _village() -> void:
	for q in [[-84, 9, 130.0], [-80, -13, 60.0], [-60, -12, 330.0]]:
		prop("outlands/tree_hut", at(q[0], q[1]), turn(q[2]), 0.95, Vector3(4.2, 5.0, 4.2), {"thatch_straw": Color(0.72, 0.34, 0.28)})
	prop("dress/generator", at(-88, -4), turn(90.0), 1.1, Vector3(1.9, 1.2, 1.1))
	for k in 4:
		prop("dress/flag_line", at(-82 + k * 8, 14 - k * 7), turn(30.0 + k * 40.0), 1.1)
	# Kites on strings over every roof
	for k in 7:
		var g := at(-88 + k * 6.0, -16 + (k * 13) % 30)
		_kite(g + Vector3(_rng.randf_range(-3, 3), _rng.randf_range(14, 24), _rng.randf_range(-3, 3)), g, FLAGS[k % FLAGS.size()], 1.0)
	marker("kite_house", at(-72, 0, 4.0))

const FLAGS := [Color(0.95, 0.36, 0.3), Color(1.0, 0.75, 0.3), Color(0.35, 0.75, 0.9), Color(0.6, 0.85, 0.45), Color(0.85, 0.5, 0.9)]

## A small kite on a string, and its bows.
func _kite(pos: Vector3, tie: Vector3, tint: Color, s := 1.0) -> Node3D:
	var n := Node3D.new()
	add_child(n)
	n.global_position = pos
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pts := [Vector3(0, 1.3, 0), Vector3(0.95, 0.35, -0.2), Vector3(0, -1.5, 0), Vector3(-0.95, 0.35, -0.2)]
	for t in [[0, 1, 2], [0, 2, 3]]:
		for k in t:
			st.set_normal(Vector3(0, 0, 1))
			st.add_vertex(pts[k] * s)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := Build.mat(tint, 0.85).duplicate() as Material
	if m is BaseMaterial3D:
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
	var flat := StandardMaterial3D.new()
	flat.albedo_color = tint
	flat.roughness = 0.9
	flat.cull_mode = BaseMaterial3D.CULL_DISABLED
	flat.backlight_enabled = true
	flat.backlight = tint * 0.6
	mi.material_override = flat
	n.add_child(mi)
	for k in 5:
		Build.box(n, Vector3(0.34, 0.16, 0.04) * s, Build.mat(FLAGS[(k + 1) % 5], 0.9),
			Vector3(sin(k * 1.4) * 0.3, -1.9 - k * 0.6, -0.25 * k) * s, Vector3(0, 0, 24.0 * (1 if k % 2 else -1)))
	Timber._shapes()
	Timber._batch(self, Timber._stick, [Timber._between(pos - Vector3(0, 0.2, 0), tie, 0.025)], Build.mat(Color(0.9, 0.88, 0.8), 0.9), 70.0)
	n.rotation = Vector3(-0.5, _rng.randf() * TAU, 0)
	n.set_meta("sway", _rng.randf() * TAU)
	n.add_to_group("small_kite")
	return n

func _stacks() -> void:
	# Storm lanterns round the feet of the stacks: the far side of each stands in its own shadow, and it was as black as a cupboard
	for k in STACKS.size():
		for j in 4:
			var a := j * TAU / 4.0 + k * 0.7
			var q: Vector2 = STACKS[k][0] + Vector2.from_angle(a) * (float(STACKS[k][1]) + 6.4)
			var g := at(q.x, q.y)
			if p.rim(q.x, q.y) > 0.86 or g.y > 8.0 or road_distance(Vector2(g.x, g.z)) < 2.6:
				continue
			prop("props/lamp_lantern", g - Vector3.UP * 0.05, _rng.randf() * 360.0, 1.0, Vector3(0.4, 2.6, 0.4))
			Build.light(self, g + Vector3.UP * 2.8, Color(1.0, 0.76, 0.45), 2.4, 13.0)
	for i in VENTS.size():
		var v := Updraft.new()
		v.radius = 3.4
		var g := at(VENTS[i].x, VENTS[i].y)
		v.height = float(STACKS[[0, 1, 2, 3][i]][2]) - g.y + 7.0
		add_child(v)
		v.global_position = g
	for k in TURBINES.size():
		var i: int = TURBINES[k]
		var c := top(i)
		var body := solid("outlands/turbine", c, look(c, at(-72, 0)), 0.92)
		var f := Vector3(sin(body.rotation.y), 0, cos(body.rotation.y))
		var at_ := c + f * 3.4
		Build.cyl(self, 0.7, 1.2, Structures.m_stone_dark(), at_ + Vector3.UP * 0.5, Vector3.ZERO, 0.5, 8)
		var lever := Build.box(self, Vector3(0.18, 1.5, 0.18), Build.mat(Color(0.85, 0.25, 0.2), 0.4, 0.3), at_ + Vector3.UP * 1.7, Vector3(0, 0, 38))
		var idx := k
		Knock.make(self, at_ + Vector3.UP * 1.5, 1.2, func(): _free(idx),
			{"only": "hammer", "hint": "It's a brake lever. It wants the hammer. Everything wants the hammer."})
		turbines.append([body, false, 0.0, lever, at_ + Vector3.UP * 1.6])
		Pickup.place(self, c - f * 5.0 + Vector3.UP * 0.7, "health", 25)
		treasure(c - f * 6.0 + f.cross(Vector3.UP) * 3.0, "credits", 60, "fr_wind_top_%d" % k)
	marker("turbine", turbines[0][4] + Vector3.UP * 3.0)
	Build.cyl(self, 1.6, 0.3, Build.mat(Color(0.9, 0.86, 0.78), 0.9), top(0, 0.1), Vector3.ZERO, 1.6, 20)
	prop("dress/flag_line", top(0) + Vector3(3.0, 0, 3.0), 20.0, 1.0)
	prop("dress/telescope", top(0) + Vector3(-3.0, 0, 2.0), 140.0)
	treasure(top(4), "credits", 90, "fr_wind_stack_4")
	treasure(top(5), "credits", 90, "fr_wind_stack_5")

func _streams() -> void:
	# From the village's launching rock to the first turbine; each turbine sends on to the next, and the last one home
	var ends := [[0, 1], [1, 2], [2, 3], [3, 0]]
	var bends := [Vector2(-58, -28), Vector2(34, -62), Vector2(62, 40), Vector2(-28, 48)]
	for i in 4:
		var a := top(ends[i][0], 4.5)
		var b := top(ends[i][1], 6.0)
		var q := p.world_at(bends[i].x, bends[i].y)
		var mid := Vector3(q.x, maxf(a.y, b.y) + 5.0, q.y)
		var out := (mid - a) * Vector3(1, 0, 1)
		var into := (b - mid) * Vector3(1, 0, 1)
		var r0: float = STACKS[ends[i][0]][1]
		var r1: float = STACKS[ends[i][1]][1]
		streams.append(WindStream.make(self, [a + out.normalized() * (r0 - 2.0), a.lerp(mid, 0.45) + Vector3.UP * 3.0, mid,
			mid.lerp(b, 0.55) + Vector3.UP * 1.0, b - into.normalized() * (r1 + 1.5), b - into.normalized() * 2.0 - Vector3.UP * 1.0],
			{"active": i == 0, "radius": 5.5}))

func _dragon() -> void:
	# It flies the whole round, all four streams end to end
	for s in streams:
		var c: Curve3D = (s as WindStream).curve
		for k in 7:
			_loop.add_point(c.sample_baked(c.get_baked_length() * k / 7.0) + Vector3.UP * 1.5)
	_loop.add_point(_loop.get_point_position(0))
	for i in _loop.point_count:
		var n := _loop.point_count - 1
		var d := (_loop.get_point_position((i + 1) % n) - _loop.get_point_position((i + n - 1) % n)) / 6.0
		_loop.set_point_in(i, -d)
		_loop.set_point_out(i, d)
	dragon = Node3D.new()
	add_child(dragon)
	Models.place(dragon, "outlands/kite_dragon", Vector3.ZERO, 0.0, 1.0, {"cloth_red": Color(0.86, 0.25, 0.2), "canvas_sail": Color(1.0, 0.8, 0.36)})
	Build.light(dragon, Vector3(0, 0, 2.0), Color(1.0, 0.7, 0.4), 1.6, 12.0)
	for k in 12:
		var hoop := Node3D.new()
		add_child(hoop)
		var r := 0.95 - k * 0.055
		Build.torus(hoop, r - 0.07, r, Build.mat(Color(0.84, 0.63, 0.3), 0.35, 0.8), Vector3.ZERO, Vector3(90, 0, 0))
		var cloth := StandardMaterial3D.new()
		cloth.albedo_color = Color(0.86, 0.25, 0.2) if k % 2 == 0 else Color(1.0, 0.8, 0.36)
		cloth.cull_mode = BaseMaterial3D.CULL_DISABLED
		cloth.roughness = 0.9
		var tube := CylinderMesh.new()
		tube.top_radius = r * 0.94
		tube.bottom_radius = r * 0.88
		tube.height = 1.5
		tube.cap_top = false
		tube.cap_bottom = false
		tube.radial_segments = 14
		tube.rings = 1
		tube.material = cloth
		var mi := MeshInstance3D.new()
		mi.mesh = tube
		mi.rotation_degrees.x = 90.0
		mi.position.z = -0.75
		hoop.add_child(mi)
		_tail.append(hoop)
	marker("dragon", top(0, 8.0))
	_place_dragon(0.0)

func _place_dragon(d: float) -> void:
	var n := _loop.get_baked_length()
	var at_ := _loop.sample_baked(fposmod(d, n))
	var f := (_loop.sample_baked(fposmod(d + 1.5, n)) - at_).normalized()
	dragon.global_transform = Transform3D(Basis.looking_at(-f, Vector3.UP).rotated(f, sin(d * 0.06) * 0.35), at_ + Vector3.UP * sin(d * 0.11) * 0.8)
	for k in _tail.size():
		var e := d - 1.7 - k * 1.45
		var q := _loop.sample_baked(fposmod(e, n)) + Vector3.UP * sin(e * 0.11 + 0.4) * 0.8 + f.cross(Vector3.UP) * sin(e * 0.5) * 0.35 * (k / 6.0)
		var g := (_loop.sample_baked(fposmod(e + 1.4, n)) - _loop.sample_baked(fposmod(e, n))).normalized()
		(_tail[k] as Node3D).global_transform = Transform3D(Basis.looking_at(-g, Vector3.UP), q)

func tick(delta: float) -> void:
	for t in turbines:
		t[2] = move_toward(t[2], 1.0 if t[1] else 0.0, delta * 0.3)
		(t[0].find_child("rotor", true, false) as Node3D).rotate_object_local(Vector3.BACK, delta * 1.5 * float(t[2]))
	for k in get_tree().get_nodes_in_group("small_kite"):
		var n := k as Node3D
		n.rotation.z = sin(Time.get_ticks_msec() * 0.0016 + float(n.get_meta("sway"))) * 0.3
	if _caught:
		# Tied up over the village, where it belongs
		var c := at(-72, 0, 19.0) + Vector3(cos(Time.get_ticks_msec() * 0.0003), 0, sin(Time.get_ticks_msec() * 0.0003)) * 3.0
		dragon.global_position = dragon.global_position.lerp(c, clampf(delta * 0.8, 0.0, 1.0))
		dragon.rotation = Vector3(0.1, dragon.rotation.y + delta * 0.3, sin(Time.get_ticks_msec() * 0.001) * 0.1)
		var lead := dragon.global_position - dragon.global_basis.z * 1.0
		for i in _tail.size():
			var h := _tail[i] as Node3D
			var pull := h.global_position - lead + Vector3.DOWN * delta * 1.2
			if pull.length() > 1.45:
				h.global_position = lead + pull.normalized() * 1.45
			if pull.length() > 0.2:
				h.look_at(h.global_position + pull.normalized() * 0.5 + Vector3(0.001, 0, 0.001),
					Vector3.UP if absf(pull.normalized().y) < 0.95 else Vector3.RIGHT)
			lead = h.global_position
		return
	var chase := Game.at_stage("long_glide", 2)
	var fast := 9.0
	if chase:
		var j: Vector3 = w.player.global_position + Vector3.UP
		var gap := dragon.global_position.distance_to(j)
		# It waits for him, pulls away when he comes near, and tires
		fast = clampf(remap(gap, 8.0, 60.0, 15.5, 8.0), 7.0, 15.5)
		var near := gap
		for h in _tail:
			near = minf(near, (h as Node3D).global_position.distance_to(j))
		if near < 3.2:
			_catch()
	_ds += fast * delta
	_place_dragon(_ds)

func _wilds() -> void:
	plant("rock_bare", 70, 0.8, 3.0, {"clear": 4.5, "zone": 2.0, "tint": Color(0.72, 0.6, 0.56)})
	plant("grass_dry", 260, 0.8, 1.7, {"clear": 2.0})
	plant("basalt", 26, 1.2, 3.0, {"solid": [0.6, 1.6], "clear": 6.0, "zone": 4.0, "tint": Color(0.42, 0.35, 0.37)})
	for q in [[-10, -20, 30.0, 1.3], [44, 6, 100.0, 1.5], [-46, 40, 200.0, 1.2], [70, -60, 300.0, 1.4], [32, 60, 20.0, 1.2]]:
		prop("dress/ruin_arch", at(q[0], q[1]), q[2], q[3], Vector3.ZERO)
	prop("dress/skeleton", at(24, 44), 70.0, 1.6)
	datapad("pad_fr_wind", at(-8, -22))
	treasure(at(100, 20), "credits", 120, "fr_wind_far")

func _people() -> void:
	var zeph := person("zeph", "Zephyrine", "Kite maker", at(-69, 3), turn(190.0),
		w._style(Color(0.9, 0.5, 0.35), Color(0.95, 0.9, 0.78), Color(0.3, 0.3, 0.4), {"scale": 1.05}), _talk_zeph)
	zeph.marker_check = func(): return "!" if Game.quest_stage("long_glide") <= 0 and not Game.is_quest_done("long_glide") else ("?" if Game.at_stage("long_glide",
		3) else "")
	var pip_ := person("gust", "Gus", "Flies the small ones", at(-79, -6), turn(150.0),
		w._style(Color(0.35, 0.7, 0.85), Color(1.0, 0.8, 0.4), Color(0.3, 0.3, 0.38), {"scale": 0.76}), _talk_gus)
	pip_.marker_check = func(): return "!" if not Game.quests.has("snapped_strings") else ("?" if Game.at_stage("snapped_strings", 1) else "")
	var spots := [top(4, 1.2), top(5, 1.2), top(6, 1.2), top(7, 1.2), at(-14, -30, 1.2), at(60, -44, 1.2)]
	for i in spots.size():
		var l := Pickup.place(self, spots[i], "kite", 1, "fr_kite_%d" % i)
		if l:
			l.add_to_group("lost_kite")
			l.collected.connect(func(_q):
				if not Game.quests.has("snapped_strings"):
					Game.start_quest("snapped_strings")
				Game.add_quest_counter("snapped_strings"))
	marker("lost_kite", spots[0])
	# Ways up to the smaller stacks
	for v in [[Vector2(44, -70), 4], [Vector2(48, 36), 5], [Vector2(18, 11), 6], [Vector2(-28, 57), 7]]:
		var u := Updraft.new()
		u.radius = 2.4
		var g := at(v[0].x, v[0].y)
		u.height = float(STACKS[v[1]][2]) - g.y + 5.0
		add_child(u)
		u.global_position = g

func _foes() -> void:
	for q in [["trooper", -20, -36], ["duskhound", -10, -48], ["scrapper", -34, -26], ["trooper", 2, 44], ["aegis", 14, 46],
			["duskhound", -4, 26], ["trooper", 60, -12], ["bulwark", 66, -24], ["duskhound", 46, -10], ["scrapper", 30, -30],
			["duskhound", 54, 24]]:
		foe(q[0], at(q[1], q[2]))
	for i in [1, 2, 3]:
		var c := top(i)
		foe("hornet", c + Vector3(3.0, 1.0, -3.0))
		foe("trooper" if i != 2 else "aegis", c + Vector3(-3.5, 0.2, -3.0))
	for q in [[-30, -40, "health"], [8, 46, "health"], [64, -10, "health"], [20, 2, "thorns"], [-40, 8, "thorns"]]:
		Pickup.place(self, at(q[0], q[1], 0.7), q[2], 25 if q[2] == "health" else 6)

# ------------------------------------------------------------------ the story
func restore() -> void:
	when_near(at(-88, -3), 12.0, _arrive)
	for k in turbines.size():
		if Game.flags.has("turbine_%d" % k) or Game.quest_stage("long_glide") >= 2 or Game.is_quest_done("long_glide"):
			_turn(k)
			turbines[k][2] = 1.0
	if Game.quest_stage("long_glide") >= 3 or Game.is_quest_done("long_glide"):
		_caught = true

func _arrive() -> void:
	if not Game.flags.has("wind_in"):
		Game.flags["wind_in"] = true
		Game.start_quest("long_glide")
		Game.say("Pip", "That's a dragon. That is a DRAGON, Jax! Oh. It's paper. I knew that.")
	if w.checkpoint.distance_to(at(-80, -2)) > 60.0:
		w._set_checkpoint(at(-80, -2, 0.5), deg_to_rad(turn(180.0)))

func _turn(k: int) -> void:
	turbines[k][1] = true
	(turbines[k][3] as Node3D).rotation_degrees.z = -38.0
	(streams[k + 1] as WindStream).set_active(true)

func _free(k: int) -> void:
	if turbines[k][1]:
		return
	Game.flags["turbine_%d" % k] = true
	_turn(k)
	Sfx.play_at("engine", turbines[k][4], 3.0, 0.5)
	FX.ring(turbines[k][4], Color(0.7, 0.95, 1.0), 10.0, 0.8)
	if not Game.quests.has("long_glide"):
		Game.start_quest("long_glide")
	if Game.at_stage("long_glide", 1):
		Game.add_quest_counter("long_glide")
		if Game.at_stage("long_glide", 2):
			Game.say("Pip", "That's the whole round open! And there goes the dragon, right down the middle of it. After it! Tail's the slow end!")
			return
	if not Game.flags.has("stream_hint"):
		Game.flags["stream_hint"] = true
		Game.notify.emit("A new stream of wind: jump into the streaks and HOLD jump to ride it.", Color(0.6, 0.95, 1.0))

func _catch() -> void:
	_caught = true
	Sfx.sting("victory")
	FX.flash(dragon.global_position, Color(1.0, 0.8, 0.4), 6.0, 0.6)
	Game.advance_quest("long_glide")
	Game.say("Pip", "GOT IT! You've got a dragon by the tail! Now... what do people normally do next?")

func _talk_zeph() -> void:
	if not Game.quests.has("long_glide"):
		Game.start_quest("long_glide")
	if not Game.flags.has("glider"):
		say([["Zephyrine", ["No glider? In Windbreak? Oh, courier. That's like going to sea without a boat.",
			"Ask at the Stormwatch, by your ship. Hollis hands them out. Come back with one and I'll show you how to fall properly."]]])
		return
	if Game.at_stage("long_glide", 0):
		say([["Zephyrine", ["You came in on foot. Nobody comes in on foot. We fly here.",
			"Or we did. The Krell put the brakes on our three turbines, and the turbines are what keeps the wind going round. Now there's one stream left, and my dragon's got loose in it."]],
			["Jax", "Your WHAT?"],
			["Zephyrine", ["It's a kite. It's nineteen metres long. I may have made it too well.", "Take the vent up to the launching rock, jump into the streaks, and open your glider. It'll carry you to the first turbine. Hit the brake, and the next stream opens. Round you go."]]], func():
				Game.advance_quest("long_glide")
				for t in turbines:
					if t[1] and Game.at_stage("long_glide", 1):
						Game.add_quest_counter("long_glide"))
	elif Game.at_stage("long_glide", 1):
		say([["Zephyrine", "Every stack with a turbine has a vent at its foot, if you fall off. You will fall off. It's fine. Everyone does."]])
	elif Game.at_stage("long_glide", 2):
		say([["Zephyrine", "It goes round and round the four streams. It's showing off. Get in behind it and grab the tail!"]])
	elif Game.at_stage("long_glide", 3):
		say([["Zephyrine", ["You caught it. By hand. In mid-air. I've been trying for a WEEK, and I built it!",
			"It'll stay up there now, on a proper rope. Look at it. It's sulking. Beautiful. Here, you've earned this three times over."]]],
			func(): Game.advance_quest("long_glide"))
	else:
		say([["Zephyrine", "I'm making a bigger one. Don't tell anybody. They worry."]])

func _talk_gus() -> void:
	if not Game.quests.has("snapped_strings"):
		say([["Gus", ["All my strings snapped. All of them! In one go! I think it was the dragon.",
			"I had six. They'll be up on the little stacks, mostly. I'm not allowed on the stacks. I'm only allowed on the ground, and the ground's RUBBISH."]]],
			func(): Game.start_quest("snapped_strings"))
	elif Game.at_stage("snapped_strings", 1):
		say([["Gus", ["All six! Even Big Kevin! I thought Big Kevin was in the SEA by now!",
			"I'm going to use thicker string. And knots. I didn't do knots last time."]]], func(): Game.advance_quest("snapped_strings"))
	elif Game.at_stage("snapped_strings", 0):
		say([["Gus", "There's a vent next to every little stack. I counted. I count things when I'm sad."]])
	else:
		say([["Gus", "Look how high Big Kevin is! He can see your ship! He says it needs a wash."]])

func point_markers() -> void:
	var best := INF
	for t in turbines:
		var d: float = (t[4] as Vector3).distance_to(w.player.global_position)
		if not t[1] and d < best:
			best = d
			w.markers["turbine"].global_position = t[4] + Vector3.UP * 3.0
	w.markers["dragon"] = dragon
	_nearest("lost_kite", 1.0)

func places() -> Array:
	return [["Kite village", p.world_at(-72, 0)], ["Launching rock", p.world_at(-72, 26)], ["Turbine", p.world_at(-28, -66)],
		["Turbine ", p.world_at(88, -22)], ["Turbine  ", p.world_at(14, 70)], ["Way back", p.world_at(-112, -3)]]
