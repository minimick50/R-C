extends Frontier
## Haven, south: the Orchard. Rows of blossom, three windmills, a red barn and nine woollies that will not go home. The Krell
## have clamped the mills. Without the mills there is no bread, and without the bread there is no harvest supper.

const PLAN := {
	"title": "The Orchard", "out": Vector2(0, 1), "res": 170, "row": 44, "gate": 32.0, "gate_h": [4.0, 5.0], "from": Vector2(-34, 96),
	"base": 7.0, "rough": 8.0, "grain": 0.011,
	"zones": [
		[Vector2(-70, 0), 13.0, 5.4, 12.0], [Vector2(8, 4), 25.0, 5.0, 14.0], [Vector2(-30, -72), 11.0, 11.0, 16.0],
		[Vector2(38, 72), 11.0, 14.0, 18.0], [Vector2(82, -28), 11.0, 18.0, 20.0], [Vector2(-28, 62), 12.0, 5.2, 10.0],
	],
	"roads": [
		[Vector2(-90, -1), Vector2(-70, 0), Vector2(-42, 3), Vector2(-16, 4)],
		[Vector2(-56, -6), Vector2(-46, -36), Vector2(-34, -62)],
		[Vector2(-22, 10), Vector2(-26, 36), Vector2(-28, 52)],
		[Vector2(20, 22), Vector2(34, 44), Vector2(38, 62)],
		[Vector2(30, -6), Vector2(54, -18), Vector2(72, -26)],
	],
}
const MILLS := [Vector2(-30, -72), Vector2(38, 72), Vector2(82, -28)]
const BARN := Vector2(8, 4)
const PEN := Vector2(-28, 62)
const POND := Vector2(-70, 46)
const FLEECE := [Color(0.97, 0.95, 0.91), Color(0.97, 0.95, 0.91), Color(0.93, 0.86, 0.76), Color(0.97, 0.95, 0.91),
	Color(0.36, 0.31, 0.33), Color(0.97, 0.95, 0.91), Color(0.95, 0.78, 0.82), Color(0.97, 0.95, 0.91), Color(0.78, 0.84, 0.95)]

var mills: Array = []            # [model, clamp, free, sails' speed]
var siege: Siege
var lights: Array = []

static func shape(a: float, b: float, h: float) -> float:
	h = maxf(h, 2.6)
	return lerpf(-2.2, h, smoothstep(9.0, 17.0, Vector2(a, b).distance_to(POND)))

func bare(a: float, b: float) -> bool:
	return Vector2(a, b).distance_to(BARN) < 24.0 or Vector2(a, b).distance_to(PEN) < 11.0

func build() -> void:
	water(0.0)
	_rows()
	_mills()
	_farm()
	_people()
	_foes()

func tick(delta: float) -> void:
	for m in mills:
		m[3] = move_toward(m[3], 1.0 if m[2] else 0.0, delta * 0.25)
		(m[0].find_child("sails", true, false) as Node3D).rotate_object_local(Vector3.BACK, -delta * 0.7 * float(m[3]))

func _rows() -> void:
	# Planted in lines, the way an orchard is
	var spots := []
	var tints := []
	var fruit := []
	for block in [[Vector2(-46, 26), 0.35, 4, 5], [Vector2(-8, -44), -0.2, 6, 4], [Vector2(56, 30), 0.5, 5, 6],
			[Vector2(-2, 88), 0.0, 5, 3], [Vector2(46, -66), 0.3, 6, 4], [Vector2(86, 22), 0.1, 3, 5]]:
		for i in block[2]:
			for j in block[3]:
				var q: Vector2 = block[0] + Vector2(i - block[2] * 0.5, j - block[3] * 0.5).rotated(block[1]) * 8.0
				var g := at(q.x, q.y)
				if p.rim(q.x, q.y) > 0.86 or bare(q.x, q.y) or road_distance(Vector2(g.x, g.z)) < 4.0 or g.y < 1.6:
					continue
				var bad := false
				for z in p.zones:
					bad = bad or q.distance_to(z[0]) < z[1] + 1.0
				if bad:
					continue
				var s := _rng.randf_range(0.56, 0.72)
				spots.append(Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3.ONE * s), g - Vector3.UP * 0.1))
				tints.append([Color(1, 1, 1), Color(1.0, 0.86, 0.9), Color(0.95, 1.0, 0.86)][_rng.randi() % 3])
				Build.collider_cyl(_trunks(), 0.4, 5.0, g + Vector3.UP * 2.4)
				for k in 3:
					var t := _rng.randf() * TAU
					fruit.append(Transform3D(Basis.from_scale(Vector3.ONE * _rng.randf_range(0.26, 0.4)),
						g + Vector3(cos(t) * _rng.randf_range(1.2, 2.6), 0.14, sin(t) * _rng.randf_range(1.2, 2.6))))
	Foliage.scatter(self, Foliage.plant("blossom"), spots, Foliage.make_material(0.0, 0.08), tints, true)
	var ball := SphereMesh.new()
	ball.radius = 0.5
	ball.height = 0.95
	ball.radial_segments = 10
	ball.rings = 6
	Timber._batch(self, ball, fruit, Build.mat(Color(0.86, 0.22, 0.16), 0.35), 80.0)
	plant("grass", 420, 0.7, 1.4, {"clear": 2.0})
	plant("flower", 200, 0.8, 1.4, {"clear": 2.2})
	plant("bush", 70, 0.8, 1.6, {"clear": 4.0})
	plant("rock", 26, 0.8, 2.0, {"clear": 4.5, "zone": 3.0})

var _trunk_body: StaticBody3D

func _trunks() -> StaticBody3D:
	if _trunk_body == null:
		_trunk_body = StaticBody3D.new()
		add_child(_trunk_body)
	return _trunk_body

func _mills() -> void:
	for i in MILLS.size():
		var c := at(MILLS[i].x, MILLS[i].y)
		var to_farm := look(c, at(BARN.x, BARN.y))
		var body := solid("outlands/windmill", c, to_farm)
		var f := Vector3(sin(deg_to_rad(to_farm)), 0, cos(deg_to_rad(to_farm)))
		var side := f.cross(Vector3.UP)
		# The clamp sits on the gallery, by the shaft
		var spot := c + side * 3.95 + Vector3.UP * 5.1
		var clamp_ := Wreckable.make(self, "krell/flak", spot, to_farm + 90.0, "MILL CLAMP", 150.0, Vector3(1.4, 1.5, 1.4), {"scale": 0.42})
		clamp_.wrecked.connect(func(_x): _freed(i))
		clamp_.set_meta("i", i)
		mills.append([body, clamp_, false, 0.0])
		var foot := c - side * 5.0
		match i:
			0:
				# A plain wooden stair
				Timber.walk(self, [foot - f * 9.5 + Vector3.UP * (Terrain.height_at((foot - f * 9.5).x, (foot - f * 9.5).z) - c.y + 0.1),
					foot - f * 1.4 + Vector3.UP * 4.9, c - side * 4.3 + Vector3.UP * 5.05], 2.0, {"posts": true})
			1:
				# A hay cart with a good spring in it
				var h := c - side * 7.4
				h.y = Terrain.height_at(h.x, h.z)
				var hay := prop("dress/hay_bale", h, to_farm, 1.7, Vector3(2.6, 1.7, 2.6))
				var b := Bouncer.make(self, h + Vector3.UP * 1.9, 1.7, 17.0, side * 1.6)
				b.shape = hay
				prop("dress/hay_bale", h + f * 3.0, 30.0, 1.0, Vector3(1.6, 1.1, 1.6))
			2:
				# Crates, one higher than the next
				for k in 3:
					var at_ := c - side * (9.6 - k * 1.9) + f * (k - 1.0) * 1.2
					at_.y = c.y - 0.4
					for j in k + 1:
						prop("props/prop_crate_wood", at_ + Vector3.UP * (j * 1.45), _rng.randf_range(-8, 8), 1.55, Vector3(1.75, 1.5, 1.75))
		marker("mill_%d" % i, c + Vector3.UP * 8.0)
		plant("bush", 6, 0.8, 1.3, {"area": [MILLS[i], 15.0], "anywhere": true, "clear": 3.0})
	marker("mill", at(MILLS[0].x, MILLS[0].y, 8.0))

func _farm() -> void:
	var c := at(BARN.x, BARN.y)
	solid("outlands/barn", c + Vector3(0, 0, 0), look(c, at(-60, 0)), 1.25)
	marker("barn", c + Vector3.UP * 11.0)
	for q in [[-4, 18, 30.0], [-7, 16, 80.0], [20, -10, 10.0], [23, -8, 50.0], [22, 14, 0.0]]:
		prop("dress/hay_bale", at(q[0], q[1]), q[2], 1.3, Vector3(2.0, 1.4, 2.0))
	prop("dress/cart", at(-10, -8), turn(40.0), 1.2, Vector3(2.4, 1.4, 3.0))
	prop("dress/well", at(-14, 16), 0.0, 1.2, Vector3(2.2, 2.4, 2.2))
	prop("dress/hover_truck", at(26, 6), turn(200.0), 1.1, Vector3(2.4, 1.6, 3.6))
	# The long table for the harvest supper, and its lanterns
	for k in 3:
		prop("props/prop_bench", at(-13 + k * 0.2, -2 + k * 3.0), turn(90.0))
	var posts := [at(-20, -10, 4.4), at(-19, 6, 4.4), at(-9, 21, 4.4), at(8, 26, 4.4)]
	for i in posts.size():
		Build.cyl(self, 0.12, 4.6, Structures.m_stone_dark(), posts[i] - Vector3.UP * 2.2, Vector3.ZERO, 0.09, 7)
		if i > 0:
			for k in 7:
				var t := (k + 0.5) / 7.0
				var q: Vector3 = posts[i - 1].lerp(posts[i], t) - Vector3.UP * 3.2 * t * (1.0 - t)
				var tint: Color = [Color(1.0, 0.7, 0.35), Color(1.0, 0.5, 0.4), Color(0.6, 0.9, 0.7)][k % 3]
				var s := Build.sphere(self, 0.24, Build.glow(tint, 2.4), q, Vector3(1, 1.2, 1), 10)
				s.visible = false
				lights.append(s)
	for k in 2:
		var l := Build.light(self, posts[k + 1] - Vector3.UP * 0.6, Color(1.0, 0.75, 0.45), 2.6, 16.0)
		l.visible = false
		lights.append(l)
	# The pen
	var pc := at(PEN.x, PEN.y)
	for k in 14:
		var a := k * TAU / 14.0
		var e := pc + Vector3(cos(a), 0, sin(a)) * 8.6
		if road_distance(Vector2(e.x, e.z)) < 5.0:
			continue
		e.y = Terrain.height_at(e.x, e.z)
		prop("props/prop_fence", e, rad_to_deg(-a) + 90.0, 1.25)
	prop("dress/hay_bale", pc + Vector3(2.0, 0, 3.0), 20.0, 1.0, Vector3(1.6, 1.1, 1.6))
	marker("pen", pc + Vector3.UP * 3.0)
	siege = Siege.new()
	add_child(siege)
	siege.global_position = c
	siege.reach = 48.0
	siege.waves = [["scrapper", "scrapper", "trooper", "trooper"], ["trooper", "hornet", "aegis", "scrapper"],
		["bulwark", "hornet", "trooper", "trooper"], ["*bruiser", "aegis", "trooper"]]
	siege.gates = [at(26, -22), at(30, 20), at(-2, 30)]
	siege.won.connect(_saved)
	siege.lost.connect(func(): Game.say("Pip", "They're IN the barn! They're writing things down! Get back here!"))
	siege.wave.connect(func(n: int):
		Game.notify.emit("Save the harvest: %d of 4" % (n + 1), Color(1.0, 0.8, 0.45)))

func _people() -> void:
	prop("dress/shrine", at(-82, -10), turn(60.0), 1.1)
	prop("props/prop_stall", at(-66, 8), turn(200.0), 1.1, Vector3(3.0, 2.4, 2.0))
	prop("dress/cart", at(-76, 8), turn(110.0), 1.1, Vector3(2.4, 1.4, 3.0))
	var nan := person("bramble", "Nan Bramble", "Orchard keeper", at(-68, -2), turn(180.0),
		w._style(Color(0.78, 0.58, 0.46), Color(0.86, 0.84, 0.82), "bun", Color(0.5, 0.3, 0.45), Color(0.95, 0.9, 0.8),
		Color(0.32, 0.28, 0.3), {"scale": 0.92}), _talk_nan)
	nan.marker_check = func(): return "!" if Game.quest_stage("harvest") <= 0 and not Game.is_quest_done("harvest") else ("?" if Game.at_stage("harvest",
		3) else "")
	var corin := person("corin", "Corin", "Woolly wrangler, first day", at(-34, 47), turn(200.0),
		w._style(Color(0.56, 0.4, 0.3), Color(0.3, 0.2, 0.14), "short", Color(0.4, 0.55, 0.35), Color(0.85, 0.75, 0.5),
		Color(0.35, 0.3, 0.26), {"hat": "cap", "scale": 0.86}), _talk_corin)
	corin.marker_check = func(): return "!" if not Game.quests.has("woollies") else ("?" if Game.at_stage("woollies", 1) else "")
	var pen := at(PEN.x, PEN.y)
	var out := [Vector2(-50, 74), Vector2(-6, 58), Vector2(-52, 30), Vector2(4, 74), Vector2(-14, 40), Vector2(-46, 88), Vector2(24, 48),
		Vector2(-60, 66), Vector2(-20, 90)]
	var done := Game.quest_stage("woollies") >= 1 or Game.is_quest_done("woollies")
	for i in out.size():
		var inside_ := done or Game.flags.has("woolly_%d" % i)
		var at_ := pen + Vector3(cos(i * 0.7) * 3.0, 0, sin(i * 0.7) * 3.0) if inside_ else at(out[i].x, out[i].y)
		var s := Woolly.make(self, at_, pen, 7.4, FLEECE[i])
		s.penned = inside_
		var idx := i
		s.home.connect(func(_x): _penned(idx))
	marker("woolly", at(out[0].x, out[0].y, 2.0))
	datapad("pad_fr_orchard", at(-60, 40))
	treasure(at(96, -34), "credits", 120, "fr_orchard_hill")
	treasure(at(30, 92), "credits", 60, "fr_orchard_far")

func _foes() -> void:
	for q in [["trooper", -36, -64], ["scrapper", -24, -62], ["trooper", -22, -78], ["hornet", -34, -84], ["scrapper", 30, 62],
			["aegis", 44, 62], ["trooper", 48, 74], ["hornet", 34, 84], ["bulwark", 72, -24], ["trooper", 84, -40], ["trooper", 92, -26],
			["scrapper", 74, -36], ["duskhound", 60, 46], ["duskhound", 56, -50]]:
		foe(q[0], at(q[1], q[2]))
	for q in [[-40, -76, "health"], [46, 80, "health"], [90, -20, "health"], [14, 28, "thorns"], [-20, -6, "thorns"]]:
		Pickup.place(self, at(q[0], q[1], 0.7), q[2], 25 if q[2] == "health" else 6)

# ------------------------------------------------------------------ the story
func restore() -> void:
	when_near(at(-88, -1), 12.0, _arrive)
	when_near(at(BARN.x, BARN.y), 22.0, func():
		if Game.at_stage("harvest", 2) and not siege.running:
			siege.start())
	for i in mills.size():
		if Game.flags.has("mill_%d" % i) or Game.quest_stage("harvest") >= 2 or Game.is_quest_done("harvest"):
			mills[i][2] = true
			mills[i][3] = 1.0
			(mills[i][1] as Wreckable).queue_free()
	if Game.quest_stage("harvest") >= 3 or Game.is_quest_done("harvest"):
		_party()

func _arrive() -> void:
	if not Game.flags.has("orchard_in"):
		Game.flags["orchard_in"] = true
		Game.start_quest("harvest")
		Game.say("Pip", "Jax. JAX. There are clouds with LEGS.")
	if w.checkpoint.distance_to(at(-78, 0)) > 60.0:
		w._set_checkpoint(at(-78, 0, 0.5), deg_to_rad(turn(180.0)))

func _freed(i: int) -> void:
	if mills[i][2]:
		return
	mills[i][2] = true
	Game.flags["mill_%d" % i] = true
	Sfx.play_at("objective", (mills[i][0] as Node3D).global_position, 3.0, 0.8)
	if not Game.quests.has("harvest"):
		Game.start_quest("harvest")
	if Game.at_stage("harvest", 1):
		Game.add_quest_counter("harvest")
		if Game.at_stage("harvest", 2):
			Game.say("Pip", "All three mills, turning! Oh. The Krell can see that too. They're heading for the BARN!")

func _party() -> void:
	for l in lights:
		(l as Node3D).visible = true

func _saved() -> void:
	if not Game.at_stage("harvest", 2):
		return
	Game.advance_quest("harvest")
	_party()
	Sfx.sting("victory")
	Game.say("Pip", "And STAY out! That's not your barn! It's not my barn either, but I'm very attached to it!")

func _penned(i: int) -> void:
	if Game.flags.has("woolly_%d" % i):
		return
	Game.flags["woolly_%d" % i] = true
	Sfx.play("objective", -4.0, 1.3)
	FX.ring(at(PEN.x, PEN.y, 0.3), Color(1.0, 0.95, 0.8), 6.0, 0.5)
	if not Game.quests.has("woollies"):
		Game.start_quest("woollies")
	if Game.at_stage("woollies", 0):
		Game.add_quest_counter("woollies")

func _talk_nan() -> void:
	if not Game.quests.has("harvest"):
		Game.start_quest("harvest")
	if Game.at_stage("harvest", 0):
		say([["Nan Bramble", ["You're the courier! Look at you. You want feeding.",
			"Well, you can't be fed. That's the trouble. The Krell have clamped my mills. All three. 'Unlicensed use of wind.' WIND!"]],
			["Jax", "Where are the clamps?"],
			["Nan Bramble", ["Up on the galleries. One's got a stair. One's got a hay cart that I've been meaning to fix the springs on. And one's up the big hill, behind some crates.", "No mills, no flour. No flour, no supper. And it's harvest supper TONIGHT."]]], func():
				Game.advance_quest("harvest")
				for m in mills:
					if m[2] and Game.at_stage("harvest", 1):
						Game.add_quest_counter("harvest"))
	elif Game.at_stage("harvest", 1):
		say([["Nan Bramble", "If you see a sail that's not turning, that's one that wants you. Mind the woollies. They bounce."]])
	elif Game.at_stage("harvest", 2):
		say([["Nan Bramble", "Never mind me! The BARN! The whole harvest's in there!"]])
	elif Game.at_stage("harvest", 3):
		say([["Nan Bramble", ["Not a single sack gone. I counted. Then I counted again, because I was enjoying it.",
			"Sit down. Sit DOWN. There's bread, there's plum jam, there's a pie with your name on it. I spelt it 'Jacks'. It's still yours."]]],
			func(): Game.advance_quest("harvest"))
	else:
		say([["Nan Bramble", "There's always a place at the table for you. And one for the little robot. It doesn't eat, but it likes to be asked."]])

func _talk_corin() -> void:
	if not Game.quests.has("woollies"):
		say([["Corin", ["Have you ever lost nine of something? On your first day?",
			"They're not clever, but they're FAST. They run away from you. So if you get behind them, they run at the pen. That's the whole job. It sounds so easy when you say it."]]],
			func(): Game.start_quest("woollies"))
	elif Game.at_stage("woollies", 1):
		say([["Corin", ["Nine! NINE! There's even the pink one! Nobody's ever got the pink one in!",
			"Nan said if I lost them I'd be on turnips. I hate turnips. You've saved my life, basically."]]],
			func(): Game.advance_quest("woollies"))
	elif Game.at_stage("woollies", 0):
		say([["Corin", "Get round the back of them and walk. Don't run. If you jump on one you'll go up in the air, and it'll look really smug."]])
	else:
		say([["Corin", "I've named them all. They're all called Dave. It saves time."]])

func point_markers() -> void:
	var best := INF
	for m in mills:
		var d: float = (m[0] as Node3D).global_position.distance_to(w.player.global_position)
		if not m[2] and d < best:
			best = d
			w.markers["mill"].global_position = (m[0] as Node3D).global_position + Vector3.UP * 9.0
	best = INF
	for s in get_tree().get_nodes_in_group("woolly"):
		var d: float = (s as Node3D).global_position.distance_to(w.player.global_position)
		if not s.penned and d < best:
			best = d
			w.markers["woolly"].global_position = (s as Node3D).global_position + Vector3.UP * 2.4

func places() -> Array:
	return [["Nan's stall", p.world_at(-70, 0)], ["The barn", p.world_at(8, 4)], ["Stair Mill", p.world_at(-30, -72)],
		["Hay Mill", p.world_at(38, 72)], ["Hill Mill", p.world_at(82, -28)], ["Woolly pen", p.world_at(-28, 62)],
		["Way back", p.world_at(-112, -1)]]
