extends Frontier
## Solenne, east: the Drowned City. An old city standing up to its knees in a spring, with a temple that opens for sunlight. Four
## mirrors stand in the court; each turns an eighth of a circle when it is hit.

const PLAN := {
	"title": "The Drowned City", "out": Vector2(1, 0), "res": 170, "row": 27, "gate": -16.0, "gate_h": [5.0, 5.0], "from": Vector2(120, -14),
	"base": 7.0, "rough": 8.0, "grain": 0.011,
	"zones": [
		[Vector2(-78, -7), 11.0, 4.6, 12.0], [Vector2(-8, -78), 10.0, 5.0, 12.0], [Vector2(-10, 80), 11.0, 5.0, 12.0],
	],
	"roads": [
		[Vector2(-88, -7), Vector2(-72, -6), Vector2(-52, -2), Vector2(-36, 0)],
		[Vector2(-76, 2), Vector2(-66, 40), Vector2(-40, 68), Vector2(-10, 78), Vector2(34, 82), Vector2(68, 66)],
		[Vector2(-74, -16), Vector2(-60, -48), Vector2(-34, -70), Vector2(-6, -78), Vector2(38, -80), Vector2(70, -62)],
	],
}
const FLOOR := 2.0               # the court, above the water
const WATER := 1.25
const TEMPLE := Vector2(60, 0)
const SOURCE := Vector2(-30, -34)
const MIRRORS := [[Vector2(-30, 12), 0], [Vector2(-2, 12), 2], [Vector2(-2, -26), 0], [Vector2(22, -26), 2]]
const LENS := Vector2(22, 10)

var beam: SunBeam
var temple: StaticBody3D
var door: Node3D
var door_block: CollisionShape3D
var siege: Siege
var _lens: MeshInstance3D

static func shape(a: float, b: float, h: float) -> float:
	var d := Vector2((a - 12.0) / 74.0, b / 62.0).length() + sin(a * 0.09) * 0.04 + sin(b * 0.12) * 0.04
	h = lerpf(maxf(h, 3.4), 0.35, 1.0 - smoothstep(0.86, 1.02, d))
	# The court, the way to it from the west, and the foot of the temple stair
	h = lerpf(h, FLOOR, 1.0 - smoothstep(0.0, 1.6, maxf(absf(a + 3.0) - 40.0, absf(b + 4.0) - 34.0)))
	h = lerpf(h, FLOOR, (1.0 - smoothstep(3.6, 5.4, absf(b + 1.0))) * smoothstep(-70.0, -58.0, a) * (1.0 - smoothstep(38.0, 42.0, a)))
	return h

func tone(a: float, b: float, h: float, c: Color) -> Color:
	if maxf(absf(a + 3.0) - 40.0, absf(b + 4.0) - 34.0) < 0.5:
		var tile := 1.0 if (int(floor(a / 4.6)) + int(floor(b / 4.6))) % 2 == 0 else 0.86
		return Color(0.74, 0.6, 0.44) * tile
	return c.lerp(Color(0.45, 0.42, 0.3), 0.7) if h < WATER else c

func bare(a: float, b: float) -> bool:
	return maxf(absf(a + 3.0) - 42.0, absf(b + 4.0) - 36.0) < 0.0 or Vector2(a, b).distance_to(TEMPLE) < 28.0

func build() -> void:
	var sheet := water(WATER)
	(sheet.material_override as ShaderMaterial).set_shader_parameter("deep", Color(0.08, 0.42, 0.45))
	_temple()
	_court()
	_ruins()
	_people()
	_foes()

func _temple() -> void:
	temple = solid("outlands/sun_temple", at(TEMPLE.x, TEMPLE.y) * Vector3(1, 0, 1) + Vector3.UP * 0.4, turn(180.0), 1.0,
		{"stone_block": Color(0.72, 0.55, 0.38)})
	# A smooth slope over the steps, for his feet
	var ramp := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = Vector3(7.0, 0.3, 17.6)
	ramp.shape = s
	temple.add_child(ramp)
	ramp.position = Vector3(0, 3.05, 17.2)
	ramp.rotation.x = atan2(6.1, 16.0)
	door = temple.find_child("door", true, false)
	var db := StaticBody3D.new()
	temple.add_child(db)
	door_block = Build.collider_box(db, Vector3(4.4, 5.4, 0.8), Vector3(0, 8.6, 8.6))
	_lens = temple.find_child("lens", true, false)
	_lens.material_override = Build.mat(Color(0.3, 0.26, 0.2), 0.3, 0.4)
	Build.light(temple, Vector3(0, 11.0, 0), Color(1.0, 0.75, 0.4), 2.4, 14.0)
	for k in [-5.0, 5.0]:
		var br := Models.place(temple, "ruins/brazier", Vector3(k, 6.0, -5.0), 0.0, 0.8)
		br.rotation_degrees.y = 0.0
	# What it was all for
	Build.cyl(temple, 0.9, 1.2, Structures.m_stone(), Vector3(0, 6.6, -4.2), Vector3.ZERO, 0.7, 8)
	marker("sun_disc", temple.to_global(Vector3(0, 8.4, -4.2)))
	marker("temple_stair", temple.to_global(Vector3(0, 2.0, 28.0)))
	if Game.quest_stage("drowned_city") < 4 and not Game.is_quest_done("drowned_city"):
		var disc := Build.cyl(temple, 0.55, 0.12, Build.glow(Color(1.0, 0.8, 0.35), 2.6), Vector3(0, 7.9, -4.2), Vector3(90, 0, 0))
		disc.name = "Disc"
		var t := disc.create_tween().set_loops()
		t.tween_property(disc, "position:y", 8.15, 1.4).set_trans(Tween.TRANS_SINE)
		t.tween_property(disc, "position:y", 7.85, 1.4).set_trans(Tween.TRANS_SINE)
	Interactable.create(temple, Vector3(0, 7.4, -3.4), "Take the Sun Disc", _take_disc, 3.2, func(): return Game.at_stage("drowned_city", 3))
	siege = Siege.new()
	add_child(siege)
	siege.global_position = temple.to_global(Vector3(0, 2.0, 26.0))
	siege.reach = 62.0
	siege.waves = [["scrapper", "scrapper", "trooper"], ["trooper", "hornet", "hornet", "scrapper"], ["trooper", "trooper", "scrapper", "*bruiser"]]
	siege.gates = [at(-34, -30), at(-34, 24), at(-44, 0)]
	siege.won.connect(func():
		if Game.at_stage("drowned_city", 2):
			Game.advance_quest("drowned_city")
			Game.say("Pip", "That's the lot. After you. No, really. It's a thousand-year-old temple. After YOU."))
	siege.lost.connect(func(): Game.say("Pip", "They've got the stair. We'll have to win it back."))
	siege.wave.connect(func(n: int):
		if n > 0:
			Game.notify.emit("Raiders: wave %d of 3" % (n + 1), Color(1.0, 0.6, 0.4)))

func _court() -> void:
	var c := at(-3, -4)
	Build.box(self, Vector3(81.0 if p.out.x != 0.0 else 69.0, 0.6, 69.0 if p.out.x != 0.0 else 81.0),
		Build.mat(Color(0.6, 0.46, 0.34), 0.9, 0.0, 0.0, "paving"), Vector3(c.x, FLOOR - 0.26, c.z))
	var src := at(SOURCE.x, SOURCE.y)
	src.y = FLOOR
	Structures.stand(self, "ruins/obelisk", src, Vector3(1.8, 6.0, 1.8), 1.0, {"stone_block": Color(0.72, 0.55, 0.38)})
	var eye := src + Vector3.UP * 2.2
	var lens := at(LENS.x, LENS.y)
	lens.y = FLOOR
	Structures.stand(self, "ruins/block", lens, Vector3(1.6, 1.2, 1.6), 0.8)
	var g := Build.sphere(self, 0.8, Build.glow(Color(1.0, 0.7, 0.3), 1.0), lens + Vector3.UP * 2.2, Vector3(0.35, 1, 1))
	g.look_at(g.global_position + Vector3(p.side.x, 0, p.side.y), Vector3.UP)
	Build.torus(self, 0.85, 1.1, Build.mat(Color(0.84, 0.63, 0.3), 0.3, 0.9), lens + Vector3.UP * 2.2, Vector3(90, turn(90.0), 0))
	Build.cyl(self, 0.2, 1.4, Build.mat(Color(0.84, 0.63, 0.3), 0.3, 0.9), lens + Vector3.UP * 1.1)
	var way := Vector3(p.side.x, 0, p.side.y)
	beam = SunBeam.make(self, eye + way * 0.9, way, lens + Vector3.UP * 2.2)
	for m in MIRRORS:
		var q := at(m[0].x, m[0].y)
		q.y = FLOOR
		beam.add_mirror(q, m[1])
		beam.mirrors[-1]["node"].add_to_group("sun_mirror")
	marker("sun_mirror", at(MIRRORS[0][0].x, MIRRORS[0][0].y, 4.0))
	beam.reached.connect(_lit)
	beam.draw.call_deferred()
	# Pillars round the court, some of them down
	for k in 18:
		var t := k / 18.0
		var q := Vector2.ZERO
		var s := t * 4.0
		if s < 1.0: q = Vector2(lerpf(-40, 34, s), -36)
		elif s < 2.0: q = Vector2(35, lerpf(-36, 28, s - 1.0))
		elif s < 3.0: q = Vector2(lerpf(34, -40, s - 2.0), 28)
		else: q = Vector2(-41, lerpf(28, -36, s - 3.0))
		if absf(q.y + 1.0) < 7.0:
			continue
		var pos := at(q.x, q.y)
		pos.y = FLOOR - 0.1
		if k % 5 == 3:
			Structures.stand(self, "ruins/column_broken", pos, Vector3(1.6, 2.4, 1.6), 1.0, {"stone_block": Color(0.74, 0.57, 0.4)}, _rng.randf() * 360.0)
		else:
			Structures.stand(self, "ruins/column", pos, Vector3(1.6, 7.0, 1.6), 1.0, {"stone_block": Color(0.74, 0.57, 0.4)}, _rng.randf() * 360.0)

func _ruins() -> void:
	var tone_ := {"stone_block": Color(0.72, 0.55, 0.38)}
	# Heads of forgotten kings, up to their chins in the spring
	for h in [[-14, -50, 30.0, 1.5], [44, 44, 210.0, 1.8], [-52, 34, 120.0, 1.3], [82, -34, 260.0, 1.5]]:
		prop("ruins/colossus_head", at(h[0], h[1], -1.4), turn(h[2]), h[3], Vector3(4.0, 5.0, 4.0) * h[3] * 0.8, tone_)
	# What is left of streets
	for k in [[-30, 46, 0.0], [-6, 50, 0.0], [20, 48, 90.0], [-36, -50, 90.0], [16, -56, 0.0], [40, -48, 90.0], [70, 34, 0.0],
			[66, -40, 90.0], [-60, -30, 45.0]]:
		prop(["ruins/court_wall", "ruins/court_wall_broken"][_rng.randi() % 2], at(k[0], k[1], -0.4), turn(k[2]), 1.0, Vector3(5.6, 3.4, 1.0), tone_)
	for k in [[-46, 14], [-24, 40], [6, 42], [34, 38], [-26, -46], [6, -48], [32, -44], [80, 20], [84, -16], [50, 30]]:
		prop(["ruins/column", "ruins/column_broken", "dress/ruin_column"][_rng.randi() % 3], at(k[0], k[1], -0.5), _rng.randf() * 360.0,
			_rng.randf_range(0.9, 1.3), Vector3(1.6, 4.0, 1.6), tone_)
	for k in [[-62, -10, 20.0], [-62, 8, -20.0]]:
		prop("ruins/gate_tower", at(k[0], k[1], -0.3), turn(90.0 + k[2] * 0.2), 0.8, Vector3(2.4, 7.0, 2.4), tone_)
	prop("dress/ruin_arch", at(-40, 0), turn(90.0), 1.9)
	for k in 26:
		var a := _rng.randf() * TAU
		var q := Vector2(12 + cos(a) * 76.0 * _rng.randf_range(0.96, 1.12), sin(a) * 64.0 * _rng.randf_range(0.98, 1.12))
		if road_distance(p.world_at(q.x, q.y)) > 3.5 and not in_pass(p.world_at(q.x, q.y).x, p.world_at(q.x, q.y).y):
			Foliage.single(self, "palm", at(q.x, q.y, -0.2), _rng.randf_range(0.9, 1.5), _rng.randf() * TAU)
	plant("grass_dry", 160, 0.8, 1.6, {"clear": 2.4})
	plant("rock_bare", 46, 0.8, 2.6, {"clear": 4.0, "zone": 3.0, "tint": Color(1.0, 0.72, 0.5)})
	plant("palm", 26, 0.9, 1.4, {"solid": [0.35, 8.0], "clear": 5.0, "zone": 4.0})
	prop("dress/skeleton", at(24, 76), 40.0, 1.5)
	datapad("pad_fr_drowned", at(-6, 44, 0.8))
	treasure(at(84, 0, 0.6), "credits", 110, "fr_drowned_back")
	treasure(temple.to_global(Vector3(0, 14.2, 7.6)), "credits", 90, "fr_drowned_top")

func _people() -> void:
	prop("props/prop_tent", at(-80, 4), turn(120.0), 1.1, Vector3(2.8, 1.6, 3.4))
	prop("props/prop_tent", at(-86, 6), turn(170.0), 1.0, Vector3(2.8, 1.6, 3.4))
	prop("dress/telescope", at(-70, -12), turn(0.0), 1.2)
	prop("dress/pots", at(-74, 4), 20.0, 1.1)
	prop("dress/cart", at(-84, -14), 60.0, 1.0, Vector3(1.8, 1.2, 2.6))
	for k in [[-77, 1, 10.0], [-82, 0, 60.0]]:
		prop("props/prop_crate_wood", at(k[0], k[1]), k[2], 0.8, Vector3(1.2, 1.0, 1.2))
	var quist := person("quist", "Professor Quist", "Has written nine books about this", at(-74, -3), turn(200.0),
		w._style(Color(0.55, 0.38, 0.28), Color(0.85, 0.85, 0.88), "bun", Color(0.9, 0.86, 0.74), Color(0.5, 0.36, 0.24),
		Color(0.4, 0.32, 0.24), {"hat": "ranger"}), _talk_quist)
	quist.marker_check = func(): return "!" if Game.quest_stage("drowned_city") <= 0 and not Game.is_quest_done("drowned_city") else ("?" if Game.at_stage("drowned_city",
		4) else "")
	var omar := person("omar", "Omar", "Digs, mostly", at(-79, 1), turn(150.0),
		w._style(Color(0.72, 0.54, 0.4), Color(0.1, 0.08, 0.06), "short", Color(0.36, 0.5, 0.62), Color(0.75, 0.62, 0.42),
		Color(0.5, 0.42, 0.3), {"hat": "goggles", "scale": 1.06}), _talk_omar)
	omar.marker_check = func(): return "!" if not Game.quests.has("city_tablets") else ("?" if Game.at_stage("city_tablets", 1) else "")
	var spots := [Vector2(-38, -32), Vector2(30, 24), Vector2(-52, 38), Vector2(44, 48), Vector2(18, -60), Vector2(76, -28)]
	for i in spots.size():
		var l := Pickup.place(self, at(spots[i].x, spots[i].y, 0.0) + Vector3.UP * 1.6, "tablet", 1, "fr_tablet_%d" % i)
		if l:
			l.add_to_group("city_tablet")
			l.collected.connect(func(_q):
				if not Game.quests.has("city_tablets"):
					Game.start_quest("city_tablets")
				Game.add_quest_counter("city_tablets"))
	marker("city_tablet", at(spots[0].x, spots[0].y, 1.5))

func _foes() -> void:
	for q in [["scrapper", -20, 20], ["trooper", 10, -10], ["hornet", 24, 18], ["duneborer", -44, 62], ["duneborer", 30, 80],
			["bruiser", 66, 60], ["trooper", -40, -62], ["scrapper", -34, -66], ["trooper", 34, -78], ["hornet", 60, -66],
			["duneborer", -4, -84], ["scrapper", 14, 22]]:
		foe(q[0], at(q[1], q[2]))
	for q in [[-12, 78, "health"], [-8, -76, "thorns"], [30, -30, "health"], [-36, 22, "thorns"]]:
		Pickup.place(self, at(q[0], q[1], 0.7), q[2], 25 if q[2] == "health" else 6)

# ------------------------------------------------------------------ the story
func restore() -> void:
	when_near(at(-86, -7), 12.0, _arrive)
	when_near(siege.global_position, 11.0, func():
		if Game.at_stage("drowned_city", 2) and not siege.running:
			siege.start())
	if Game.quest_stage("drowned_city") >= 2 or Game.is_quest_done("drowned_city"):
		var right := [3, 1, 1, 3]
		for i in beam.mirrors.size():
			beam.mirrors[i]["step"] = right[i]
			(beam.mirrors[i]["head"] as Node3D).rotation.y = right[i] * PI / 4.0
		beam.done = true
		_open(false)

func _arrive() -> void:
	if not Game.flags.has("drowned_in"):
		Game.flags["drowned_in"] = true
		Game.start_quest("drowned_city")
		Game.say("Pip", "Water. Real water, and lots of it, in a desert. Somebody's spring got out.")
	if w.checkpoint.distance_to(at(-80, -6)) > 60.0:
		w._set_checkpoint(at(-80, -6, 0.5), deg_to_rad(turn(180.0)))

func _open(slow := true) -> void:
	_lens.material_override = Build.glow(Color(1.0, 0.82, 0.45), 4.5)
	door_block.set_deferred("disabled", true)
	if slow:
		var t := door.create_tween()
		t.tween_property(door, "position:y", door.position.y - 5.3, 2.6).set_trans(Tween.TRANS_QUAD)
		FX.shake_near(door.global_position, 0.8)
		Sfx.play_at("engine", door.global_position, 4.0, 0.4)
	else:
		door.position.y -= 5.3

func _lit() -> void:
	Sfx.sting("item")
	FX.flash(beam.goal, Color(1.0, 0.85, 0.5), 5.0, 0.6)
	FX.beam(beam.goal, _lens.global_position, Color(1.0, 0.85, 0.5), 0.5, 0.9)
	_open()
	if not Game.quests.has("drowned_city"):
		Game.start_quest("drowned_city")
	while Game.quest_stage("drowned_city") < 2 and Game.is_quest_active("drowned_city"):
		Game.advance_quest("drowned_city")
	Game.say("Pip", "The light's through! The door's opening! And I can hear Krell boots. Of COURSE I can.")

func _take_disc() -> void:
	var d := temple.get_node_or_null("Disc")
	if d:
		d.queue_free()
	Sfx.sting("item")
	FX.flash(temple.to_global(Vector3(0, 8.0, -4.2)), Color(1.0, 0.85, 0.4), 3.0, 0.5)
	Game.advance_quest("drowned_city")
	Game.say("Pip", "In my experience this is when the giant boulder happens. ...No? Lovely.")

func _talk_quist() -> void:
	if not Game.quests.has("drowned_city"):
		Game.start_quest("drowned_city")
	if Game.at_stage("drowned_city", 0):
		say([["Professor Quist",
			["Don't step in the water, you'll disturb the... oh, never mind, you've stepped in it. Everybody steps in it.",
			"Old Solenne! The first city on this world. That temple hasn't been opened in a thousand years, and I have been standing in front of it for two."]],
			["Jax", "Have you tried knocking?"],
			["Professor Quist", ["It isn't that sort of door. It opens for sunlight. The obelisk in the court throws a beam, and those four mirrors used to carry it to the great lens.", "Somebody has turned them. Hit one, and it moves an eighth. Gently! ...Fine. Not gently."]]], func():
				if Game.at_stage("drowned_city", 0):
					Game.advance_quest("drowned_city"))
	elif Game.at_stage("drowned_city", 1):
		say([["Professor Quist", "Start from the obelisk and follow the light. If a mirror stands at forty-five degrees to the beam, the beam turns a corner. That is chapter four of my third book."]])
	elif Game.at_stage("drowned_city", 2):
		say([["Professor Quist", "Raiders! On my STAIR! Go and stand on it! Aggressively!"]])
	elif Game.at_stage("drowned_city", 3):
		say([["Professor Quist", "It's open. It's OPEN. I can't look. You go. Tell me everything. Touch nothing. Bring me the disc."]])
	elif Game.at_stage("drowned_city", 4):
		say([["Professor Quist",
			["The Sun Disc. Do you know what this is? It's a dinner plate. The most important dinner plate in the history of the world.",
			"They built all of that... to keep a plate warm. Oh, this is going to be book ten."]]],
			func(): Game.advance_quest("drowned_city"))
	else:
		say([["Professor Quist", "Chapter one: 'A courier hits things until history happens.' It's a working title."]])

func _talk_omar() -> void:
	if not Game.quests.has("city_tablets"):
		say([["Omar", ["Quick question. If you had six priceless tablets in a box, and then you had a box...",
			"They're round the city somewhere. Birds, maybe. Big birds. Please don't tell the Professor."]]],
			func(): Game.start_quest("city_tablets"))
	elif Game.at_stage("city_tablets", 1):
		say([["Omar", ["Four, five, six! You're a hero. A quiet hero. A hero who never mentions this.",
			"What do they say? No idea. I think that one's a shopping list."]]], func(): Game.advance_quest("city_tablets"))
	elif Game.at_stage("city_tablets", 0):
		say([["Omar", "Act natural. Look like somebody who isn't looking for tablets."]])
	else:
		say([["Omar", "It WAS a shopping list. 'Fish. Rope. Bigger boat.'"]])

func point_markers() -> void:
	_nearest("city_tablet")
	_nearest("sun_mirror", 4.6)

func places() -> Array:
	return [["Quist's dig", p.world_at(-78, -6)], ["Mirror court", p.world_at(-6, -4)], ["Sun Temple", p.world_at(60, 0)],
		["North road", p.world_at(-8, -78)], ["South road", p.world_at(-10, 80)], ["Way back", p.world_at(-112, -7)]]
