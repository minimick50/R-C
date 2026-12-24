extends Frontier
## Embrys, east: the Glassworks. A furnace on a rock in the middle of a ring of lava. Slag buckets on cables are the only way
## over; vents of steam throw anyone who steps on them a long way up.

const PLAN := {
	"title": "The Glassworks", "out": Vector2(1, 0), "res": 170, "row": 57, "gate": 100.0, "gate_h": [5.6, 6.4], "from": Vector2(104, 107),
	"base": 8.0, "rough": 7.0, "grain": 0.014,
	"zones": [
		[Vector2(-72, 36), 12.0, 7.0, 10.0], [Vector2(28, -84), 12.0, 7.5, 10.0], [Vector2(90, 30), 11.0, 7.5, 10.0], [Vector2(-10, 88), 10.0, 7.0, 10.0],
		[Vector2(-44.3, 20.3), 5.0, 7.0, 9.0], [Vector2(-34.0, 39.8), 5.0, 7.0, 9.0], [Vector2(64.3, -46.3), 5.0, 7.0, 9.0],
		[Vector2(81.6, 15.7), 5.0, 7.0, 9.0], [Vector2(-41.1, -28.2), 5.0, 7.0, 9.0],
	],
	"roads": [
		[Vector2(-88, 39), Vector2(-72, 36), Vector2(-56, 27), Vector2(-42.8, 19.9)],
		[Vector2(-74, 26), Vector2(-68, -24), Vector2(-46, -62), Vector2(-10, -82), Vector2(28, -86), Vector2(62, -68), Vector2(84, -28), Vector2(90, 24)],
		[Vector2(-66, 46), Vector2(-40, 78), Vector2(-10, 88), Vector2(34, 84), Vector2(70, 62), Vector2(88, 40)],
	],
}
const LAVA := 1.2
const ISLE := Vector2(18, 0)
const ISLE_R := 27.0
const MOAT_R := 55.0
## Little rocks in the lava: [place, radius, height]
const STONES := [[Vector2(-12.2, 23.1), 5.0, 6.0], [Vector2(45.6, -27.6), 5.5, 8.0], [Vector2(-21.7, -19.0), 4.5, 5.0]]
## The cables: which way from the middle of the isle, from how far out to how far in, and the heights of the two ends
const LINES := [[Vector2(-0.95, 0.31), 58.5, 30.0, 7.2, 7.2], [Vector2(-34.0, 26.0), 58.5, 45.6, 7.2, 6.2],
	[Vector2(1.0, -1.0), 58.5, 46.0, 7.2, 8.2], [Vector2(0.97, 0.24), 58.5, 30.0, 7.2, 7.2]]
const HUES := [Color(0.25, 0.55, 1.0), Color(0.3, 1.0, 0.5), Color(0.75, 0.4, 1.0), Color(1.0, 0.3, 0.2)]

var siege: Siege
var furnace: StaticBody3D
var phoenix: Node3D
var _bird: MeshInstance3D
var _puffs := 0

static func shape(a: float, b: float, h: float) -> float:
	var q := Vector2(a, b)
	var d := q.distance_to(ISLE)
	var ang := atan2(b - ISLE.y, a - ISLE.x)
	var wob := sin(ang * 5.0) * 1.6 + sin(ang * 11.0 + 1.0) * 0.8
	h = maxf(h, 5.0)
	h = lerpf(h, -0.6, 1.0 - smoothstep(MOAT_R - 2.0, MOAT_R + 2.4, d + wob))
	h = lerpf(h, 7.0, 1.0 - smoothstep(ISLE_R - 2.0, ISLE_R + 2.0, d + wob))
	for s in STONES:
		h = lerpf(h, s[2], 1.0 - smoothstep(s[1] - 1.0, s[1] + 1.4, q.distance_to(s[0])))
	# A notch where each bucket comes in, so that it hangs clear of the bank
	for l in LINES:
		var u: Vector2 = (l[0] as Vector2).normalized()
		for k in [1, 2]:
			h = lerpf(h, -0.6, 1.0 - smoothstep(3.0 if k == 1 else 2.2, 4.2 if k == 1 else 3.0,
				q.distance_to(ISLE + u * (float(l[k]) + (0.8 if k == 1 else 0.6)))))
	return h

func tone(a: float, b: float, h: float, c: Color) -> Color:
	var d := Vector2(a, b).distance_to(ISLE)
	if d < ISLE_R:
		return c.lerp(Color(0.2, 0.17, 0.2), 0.75)
	return c.lerp(Color(0.5, 0.16, 0.06), clampf((LAVA + 2.0 - h) / 3.0, 0.0, 1.0) * 0.8)

func bare(a: float, b: float) -> bool:
	return Vector2(a, b).distance_to(ISLE) < MOAT_R + 1.0

func tick(_delta: float) -> void:
	burn_below(LAVA + 0.5)

func build() -> void:
	var lava := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2.ONE * (MOAT_R + 8.0) * 2.0
	lava.mesh = pm
	lava.material_override = Ashlands.m_lava()
	lava.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(lava)
	var c := p.world_at(ISLE.x, ISLE.y)
	lava.position = Vector3(c.x, LAVA, c.y)
	for k in 6:
		var a := k * TAU / 6.0
		Build.light(self, Vector3(c.x + cos(a) * 41.0, LAVA + 3.0, c.y + sin(a) * 41.0), Color(1.0, 0.42, 0.14), 3.0, 26.0)
	_works()
	_buckets()
	_rim()
	_people()
	_foes()

func _isle(a: float, b: float, lift := 0.0) -> Vector3:
	return at(ISLE.x + a, ISLE.y + b, lift)

func _works() -> void:
	furnace = solid("outlands/glass_furnace", _isle(8, -4), turn(180.0), 1.0, {"rust_pipe": Color(0.5, 0.3, 0.22)})
	Build.light(self, furnace.to_global(Vector3(0, 3.0, 7.5)), Color(1.0, 0.6, 0.25), 3.4, 15.0)
	var bel := furnace.to_global(Vector3(-7.6, 2.0, 0.4))
	marker("bellows", bel + Vector3.UP * 3.2)
	Knock.make(self, bel, 1.9, _puff, {"only": "hammer", "once": false, "hint": "That's the bellows. It wants a good thump with the hammer."})
	phoenix = prop("outlands/phoenix", _isle(-8, 13), turn(150.0), 1.0, Vector3(2.6, 2.4, 2.6))
	_bird = phoenix.find_child("glass", true, false)
	marker("glass_bird", phoenix.global_position + Vector3.UP * 5.0)
	_colour_bird()
	# Benches, moulds, racks of finished pieces
	for k in 9:
		var a := 0.4 + k * 0.5
		var q := _isle(cos(a) * 19.0, sin(a) * 19.0)
		var h := _rng.randf_range(0.6, 1.5)
		Build.box(self, Vector3(2.2, 0.16, 0.9), Structures.m_wood_dark(), q + Vector3.UP * 0.95, Vector3(0, rad_to_deg(-a) + 90.0, 0))
		for side in [-0.9, 0.9]:
			Build.box(self, Vector3(0.12, 0.95, 0.7), Structures.m_wood_dark(), q + Vector3(-sin(a), 0, cos(a)) * side + Vector3.UP * 0.47,
				Vector3(0, rad_to_deg(-a) + 90.0, 0))
		for i in 3:
			var g := Build.sphere(self, 0.2 * h, Build.glow(HUES[(k + i) % 4], 1.4),
				q + Vector3(-sin(a), 0, cos(a)) * (i - 1) * 0.65 + Vector3.UP * (1.05 + 0.2 * h), Vector3(1, 1.4, 1), 12)
			g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			g.visibility_range_end = 90.0
	prop("krell/stack", _isle(17, -14, -0.4), 0.0, 0.62)
	prop("dress/pipe_stack", _isle(16, 4), 30.0, 1.1, Vector3(2.4, 1.2, 3.0))
	prop("dress/generator", _isle(15, -20), 60.0, 1.1, Vector3(1.9, 1.2, 1.1))
	siege = Siege.new()
	add_child(siege)
	siege.global_position = _isle(0, 6)
	siege.reach = 50.0
	siege.waves = [["magmite", "magmite", "scrapper"], ["trooper", "trooper", "hornet", "magmite"], ["magmite", "trooper", "hornet", "*bruiser"]]
	siege.gates = [_isle(-20, -6), _isle(4, 22), _isle(20, 10)]
	siege.won.connect(_cooled)
	siege.lost.connect(func(): Game.say("Pip", "We can't leave it now, it's still soft!"))
	siege.wave.connect(func(n: int):
		if n > 0:
			Game.notify.emit("The glass is cooling: %d of 3" % (n + 1), Color(1.0, 0.75, 0.45)))

func _colour_bird() -> void:
	var on := Game.is_quest_done("glassworks") or Game.quest_stage("glassworks") >= 4
	_bird.material_override = Build.glow(Color(1.0, 0.42, 0.16), 2.6) if on else (Build.mat(Color(0.5, 0.55, 0.6, 0.55), 0.08,
		0.2) if Game.quest_stage("glassworks") < 3 else Build.glow(Color(1.0, 0.25, 0.1), 1.0))

## A cable with a bucket on it. `ends` are places to step on and off, at their own heights.
func _line(ends: Array, wait := 2.2) -> void:
	var a: Vector3 = ends[0]
	var b: Vector3 = ends[1]
	var m := Mover.make(self, [a, b], Vector3.ZERO, {"speed": 6.5, "wait": wait})
	Models.place(m, "outlands/slag_bucket", Vector3.ZERO, look(a, b) + 0.0)
	var cs := CollisionShape3D.new()
	var s := CylinderShape3D.new()
	s.radius = 1.95
	s.height = 1.6
	cs.shape = s
	cs.position.y = -0.8
	m.add_child(cs)
	var d := (b - a).normalized()
	var steel := Structures.m_metal()
	for e in [[a, -1.0], [b, 1.0]]:
		var foot: Vector3 = e[0] + d * Vector3(1, 0, 1) * float(e[1]) * 4.6
		var g := Terrain.height_at(foot.x, foot.z)
		var top: float = (e[0] as Vector3).y + 5.4
		for k in [-1.0, 1.0]:
			var side: Vector3 = Vector3(-d.z, 0, d.x) * 1.7 * k
			Timber._batch(self, Timber._stick, [Timber._between(Vector3(foot.x, g - 0.5, foot.z) + side, Vector3(foot.x, top, foot.z), 0.34)], steel)
	Timber._batch(self, Timber._stick, [Timber._between(a - d * 4.6 + Vector3.UP * 5.4, b + d * 4.6 + Vector3.UP * 5.4, 0.1)], Structures.m_dark())

func _buckets() -> void:
	Timber._shapes()
	# From the bank straight to the isle in the west and the east; in the north and south only as far as a rock in the lava, and
	# a good jump from there
	for l in LINES:
		_line([_cable(l[0].x, l[0].y, l[1], l[3]), _cable(l[0].x, l[0].y, l[2], l[4])])
	# Steam: step on it and go
	var bank := _cable(-0.902, -0.431, 61.0, 0.0)
	for v in [[Vector3(bank.x, Terrain.height_at(bank.x, bank.z), bank.z), 18.5], [at(STONES[2][0].x, STONES[2][0].y), 19.0],
			[at(6, -16), 15.0], [at(STONES[1][0].x, STONES[1][0].y), 17.0]]:
		_vent(v[0], v[1])

## A place r metres from the middle of the isle, in the direction (a, b), at this height.
func _cable(a: float, b: float, r: float, y: float) -> Vector3:
	var d := Vector2(a, b).normalized() * r
	var q := p.world_at(ISLE.x + d.x, ISLE.y + d.y)
	return Vector3(q.x, y, q.y)

func _vent(pos: Vector3, power: float) -> void:
	prop("dress/vent", pos, _rng.randf() * 360.0, 1.7)
	Bouncer.make(self, pos + Vector3.UP * 0.5, 1.7, power)
	var st := CPUParticles3D.new()
	st.amount = 18
	st.lifetime = 1.3
	st.direction = Vector3.UP
	st.spread = 7.0
	st.initial_velocity_min = 5.0
	st.initial_velocity_max = 9.0
	st.gravity = Vector3(0, 1.0, 0)
	st.scale_amount_min = 0.8
	st.scale_amount_max = 2.0
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	st.mesh = q
	st.material_override = FX._puff_material()
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 0.95, 0.9, 0.5))
	fade.set_color(1, Color(1, 1, 1, 0.0))
	st.color_ramp = fade
	st.position = pos + Vector3.UP * 0.4
	add_child(st)

func _rim() -> void:
	# Fingers of black glass leaning over the lava
	for k in 34:
		var a := k * TAU / 34.0 + _rng.randf_range(-0.05, 0.05)
		var r := MOAT_R + _rng.randf_range(2.0, 9.0)
		var q := Vector2(ISLE.x + cos(a) * r, ISLE.y + sin(a) * r)
		var g := p.world_at(q.x, q.y)
		if road_distance(g) < 5.0 or p.zones.any(func(e): return e[0].distance_to(q) < e[1] + 6.0):
			continue
		prop("dress/crystals", at(q.x, q.y, -0.3), _rng.randf() * 360.0, _rng.randf_range(1.2, 3.0), Vector3.ZERO,
			{"glow_cool": HUES[k % 4], "glow_crystal": HUES[k % 4]})
	plant("basalt", 90, 0.8, 2.2, {"clear": 4.0, "zone": 3.0})
	plant("rock_bare", 50, 0.8, 2.6, {"clear": 4.0, "zone": 3.0, "tint": Color(0.42, 0.34, 0.36)})

func _people() -> void:
	var hut := prop("krell/hut", at(-80, 46), turn(140.0), 0.68, Vector3(5.4, 3.0, 3.6), {"paint_krell": Color(0.35, 0.55, 0.6)})
	hut.name = "SableHut"
	prop("dress/pots", at(-74, 44), 0.0, 1.1)
	prop("props/prop_bench", at(-70, 42), turn(90.0))
	var sable := person("sable", "Sable", "Glassblower", at(-70, 34), turn(180.0),
		w._style(Color(0.5, 0.36, 0.3), Color(0.9, 0.4, 0.2), "long", Color(0.25, 0.22, 0.26), Color(0.9, 0.5, 0.25), Color(0.2, 0.18, 0.2),
		{"hat": "goggles"}), _talk_sable)
	sable.marker_check = func():
		if Game.quest_stage("glassworks") <= 0 and not Game.is_quest_done("glassworks"): return "!"
		return "?" if Game.at_stage("glassworks", 4) or Game.at_stage("small_birds", 1) else ""
	var spots := [at(STONES[0][0].x, STONES[0][0].y, 0.9), at(STONES[1][0].x, STONES[1][0].y, 0.9) + Vector3(2.4, 0, 0), at(30, -88, 0.9), at(94, 34, 0.9)]
	for i in 4:
		var l := Pickup.place(self, spots[i], "sand_%d" % i, 1, "fr_sand_%d" % i)
		if l:
			l.add_to_group("glass_sand")
			l.collected.connect(func(_q): _on_sand())
	marker("glass_sand", spots[0])
	var birds := [at(-60, -44, 0.9), at(STONES[2][0].x, STONES[2][0].y, 8.6), at(-14, 92, 0.9), at(66, 66, 0.9),
		furnace.to_global(Vector3(3.6, 0.4, -6.6)) + Vector3.UP * 0.6, at(88, -34, 0.9)]
	for i in birds.size():
		var l := Pickup.place(self, birds[i], "glass_bird", 1, "fr_bird_%d" % i)
		if l:
			l.add_to_group("small_bird")
			l.collected.connect(func(_q):
				if not Game.quests.has("small_birds"):
					Game.start_quest("small_birds")
				Game.add_quest_counter("small_birds"))
	marker("small_bird", birds[0])
	datapad("pad_fr_glass", _isle(12, 12))
	treasure(at(STONES[1][0].x - 2.0, STONES[1][0].y + 1.0), "credits", 110, "fr_glass_stone")

func _foes() -> void:
	for q in [["magmite", -64, -10], ["magmite", -56, -52], ["trooper", -4, -86], ["trooper", 22, -78], ["bruiser", 36, -86],
			["hornet", 60, -66], ["magmite", 80, -34], ["trooper", 86, 24], ["trooper", 96, 28], ["hornet", 84, 38], ["magmite", 50, 78],
			["scrapper", -34, 82], ["scrapper", -6, 84], ["hornet", 10, 88]]:
		foe(q[0], at(q[1], q[2]))
	for q in [[-70, -28, "health"], [20, -88, "thorns"], [88, -20, "health"], [30, 88, "thorns"]]:
		Pickup.place(self, at(q[0], q[1], 0.7), q[2], 25 if q[2] == "health" else 6)
	Pickup.place(self, _isle(-14, -14, 0.7), "health", 25)

# ------------------------------------------------------------------ the story
func restore() -> void:
	when_near(at(-86, 39), 12.0, _arrive)
	when_near(siege.global_position, 24.0, func():
		if Game.at_stage("glassworks", 3) and not siege.running:
			siege.start())

func _arrive() -> void:
	if not Game.flags.has("glass_in"):
		Game.flags["glass_in"] = true
		Game.start_quest("glassworks")
		Game.say("Pip", "Lava. A ring of lava. With buckets. Jax, I know that face, and the answer is no.")
	if w.checkpoint.distance_to(at(-78, 37)) > 60.0:
		w._set_checkpoint(at(-78, 37, 0.5), deg_to_rad(turn(180.0)))

func _on_sand() -> void:
	Game.add_xp(15)
	if not Game.quests.has("glassworks"):
		Game.start_quest("glassworks")
	if Game.at_stage("glassworks", 1):
		Game.add_quest_counter("glassworks")
		if Game.at_stage("glassworks", 2):
			Game.say("Pip", "That's all four colours. The furnace is on the island. The bellows are the bit that looks like a lung.")

func _puff() -> void:
	var bel := furnace.to_global(Vector3(-7.6, 2.0, 0.4))
	Sfx.play_at("boost", bel, 2.0, 0.6)
	FX.dust(bel + Vector3.UP, 8, 0.9, Color(1.0, 0.8, 0.6, 0.6), 3.0)
	FX.explosion(furnace.to_global(Vector3(0, 14.5, 0)), 1.6 + _puffs * 0.5)
	if Game.at_stage("glassworks", 2):
		_puffs += 1
		Game.add_quest_counter("glassworks")
		if Game.at_stage("glassworks", 3):
			_colour_bird()
			Game.say("Pip", "It's pouring! The Phoenix is filling up! And here come some very jealous rocks.")
			siege.start()

func _cooled() -> void:
	if not Game.at_stage("glassworks", 3):
		return
	Game.advance_quest("glassworks")
	_colour_bird()
	FX.flash(phoenix.global_position + Vector3.UP * 5.0, Color(1.0, 0.6, 0.25), 8.0, 0.8)
	FX.ring(phoenix.global_position + Vector3.UP * 0.5, Color(1.0, 0.6, 0.25), 14.0, 1.0)
	Sfx.sting("victory")
	Game.say("Pip", "Oh. Oh, Jax. Look at it.")

func _talk_sable() -> void:
	if not Game.quests.has("glassworks"):
		Game.start_quest("glassworks")
	if Game.at_stage("small_birds", 1):
		say([["Sable",
			["Six little birds. I made one every year I didn't finish the big one. I stopped at six because it was getting depressing.",
			"Look, this one's got a wonky beak. I was very sad that year. Thank you."]]], func(): Game.advance_quest("small_birds"))
	elif Game.at_stage("glassworks", 0):
		say([["Sable", ["A customer! Sorry. Force of habit. I haven't had a customer since the lava came round the back.",
			"See the bird on the island? That's the Phoenix. Thirty years' work, and it's clear glass, because I never had the sand to colour it."]],
			["Jax", "What colours?"],
			["Sable", ["Blue, green, violet and red. Blue's on a rock in the lava, green's on a taller rock in the lava. The Krell have the other two.", "The buckets still run. They're quite safe if you don't fall off. Then give the bellows four good whacks and stand back."]]], func():
				Game.advance_quest("glassworks")
				for i in 4:
					if Game.collected.has("fr_sand_%d" % i) and Game.at_stage("glassworks", 1):
						Game.add_quest_counter("glassworks"))
	elif Game.at_stage("glassworks", 1):
		say([["Sable", "Two on rocks, two with the Krell. If a vent's steaming, stand on it. That's not safety advice, that's just how I get about."]])
	elif Game.at_stage("glassworks", 2):
		say([["Sable", "Four whacks on the bellows. Big ones. It's temperamental. So am I."]])
	elif Game.at_stage("glassworks", 3):
		say([["Sable", "Don't stand HERE, stand THERE! It's still soft! If a magmite so much as breathes on it..."]])
	elif Game.at_stage("glassworks", 4):
		say([["Sable", ["Thirty years. I thought when I finally saw it I'd say something clever.",
			"...It's a really good bird, isn't it?"]], ["Pip", "It's the best bird."]], func(): Game.advance_quest("glassworks"))
	elif not Game.quests.has("small_birds"):
		say([["Sable", "There were some little birds, too. I made one every year I didn't finish the big one. The magmites pinch them, they like shiny things. If you see any..."]], func(): Game.start_quest("small_birds"))
	else:
		say([["Sable", "You can see it from the landing pad at night. People keep asking me what it's for. It's not FOR anything. It's a bird."]])

func point_markers() -> void:
	_nearest("glass_sand", 1.0)
	_nearest("small_bird", 1.0)

func places() -> Array:
	return [["Sable's hut", p.world_at(-74, 38)], ["The Furnace", p.world_at(26, -4)], ["The Phoenix", p.world_at(10, 13)],
		["Krell post", p.world_at(28, -86)], ["East bank", p.world_at(90, 30)], ["Way back", p.world_at(-112, 39)]]
