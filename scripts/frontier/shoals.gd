extends Frontier
## Oriel, east: the Shoals. A bay where the sea comes in and goes out again every minute or so. When it is out there are ways over
## the sand; when it is in, Jax can swim to places that stand too high the rest of the time.

const PLAN := {
	"title": "The Shoals", "out": Vector2(1, 0), "res": 170, "row": 69, "gate": 126.0, "gate_h": [2.8, 3.6], "from": Vector2(122, 126),
	"base": -1.4, "rough": 2.0, "grain": 0.016,
	"zones": [
		[Vector2(-76, 36), 19.0, 4.4, 12.0], [Vector2(32, -12), 13.0, 4.6, 8.0], [Vector2(-16, -76), 11.0, 4.4, 9.0], [Vector2(84, 52), 14.0, 4.4, 9.0],
	],
	"roads": [
		[Vector2(-90, 37), Vector2(-74, 36), Vector2(-52, 34), Vector2(-26, 40), Vector2(-8, 34), Vector2(14, 30)],
		[Vector2(-54, 28), Vector2(-24, 10), Vector2(6, -2), Vector2(24, -10)],
		[Vector2(-66, 22), Vector2(-52, -20), Vector2(-34, -54), Vector2(-20, -70)],
		[Vector2(14, 30), Vector2(36, 38), Vector2(52, 50), Vector2(72, 52)],
		[Vector2(-6, -72), Vector2(20, -66), Vector2(38, -60)],
	],
}
const LOW := 0.25
const HIGH := 3.15
const BAR := 1.15                # how high the ways over the sand are
const STACK := Vector2(56, -58)
const WRECK := Vector2(12, 52)

var tide := LOW
var lit := false
var tower: StaticBody3D
var boss: Enemy
var _t := 0.0
var _sea: MeshInstance3D
var _rising := true
var _beams: Node3D
var _floats: Array = []          # things that ride on the water: [node, x, z, phase]

static func _line(q: Vector2, pts: Array) -> float:
	var best := 1e9
	for i in pts.size() - 1:
		var ab: Vector2 = pts[i + 1] - pts[i]
		best = minf(best, q.distance_to(pts[i] + ab * clampf((q - pts[i]).dot(ab) / ab.length_squared(), 0.0, 1.0)))
	return best

static func shape(a: float, b: float, h: float) -> float:
	var q := Vector2(a, b)
	h = minf(h, 5.0)
	for r in PLAN["roads"]:
		var d := _line(q, r)
		if d < 9.0:
			h = maxf(h, lerpf(BAR + sin(a * 0.4) * 0.12, -1.6, smoothstep(3.0, 9.0, d)))
	h = maxf(h, lerpf(BAR, -1.6, smoothstep(11.0, 18.0, q.distance_to(WRECK))))
	# A stack of rock with a flat top, too steep to climb from the sand
	h = maxf(h, lerpf(4.2, -1.6, smoothstep(4.6, 6.0, q.distance_to(STACK))))
	# The mainland, along the side he comes in from
	return maxf(h, lerpf(-1.6, 4.4, smoothstep(-84.0, -100.0, a)))

func tone(_a: float, _b: float, h: float, c: Color) -> Color:
	return c.lerp(Color(0.86, 0.76, 0.6) if h > 0.2 else Color(0.5, 0.52, 0.46), clampf((3.6 - h) / 1.6, 0.0, 1.0) * 0.85)

func bare(_a: float, b: float) -> bool:
	return Terrain.height_at(p.world_at(_a, b).x, p.world_at(_a, b).y) < 3.4

func build() -> void:
	_sea = water(LOW)
	_tower()
	_sands()
	_isles()
	_people()
	_foes()

func tick(delta: float) -> void:
	if not is_instance_valid(w.player):
		return
	_t += delta
	# In for a third of the time, out for a third, and on the move in between
	var k := 0.5 - 0.5 * cos(_t * TAU / 84.0)
	k = smoothstep(0.22, 0.78, k)
	var before := tide
	tide = lerpf(LOW, HIGH, k)
	_sea.position.y = tide
	var here_ := inside(w.player.global_position.x, w.player.global_position.z, 1.05)
	Terrain.water_level = tide if here_ else -1000.0
	if here_ and absf(tide - before) > 0.00001:
		var up := tide > before
		if up != _rising:
			_rising = up
			Sfx.play("amb_wind", -6.0, 0.7)
			Game.notify.emit("The tide is coming in." if up else "The tide is going out.", Color(0.5, 0.9, 1.0))
	for f in _floats:
		var g := Terrain.height_at(f[1], f[2])
		(f[0] as Node3D).position = Vector3(f[1], maxf(g, tide - 0.12) + sin(_t * 1.3 + f[3]) * 0.05, f[2])
		(f[0] as Node3D).rotation.z = sin(_t * 1.1 + f[3]) * 0.05 if tide > g + 0.3 else 0.12
	if _beams:
		_beams.rotation.y += delta * 0.6

func _exit_tree() -> void:
	super()
	Terrain.water_level = -1000.0

func _tower() -> void:
	var c := at(32, -12)
	tower = solid("outlands/lighthouse", c, turn(0.0))
	Timber.spiral(self, c, 5.5, c.y + 0.15, c.y + 20.4, deg_to_rad(90.0 - turn(180.0)), 2.25, 1.9)
	marker("lamp_room", c + Vector3.UP * 21.0)
	Interactable.create(self, c + Vector3(0, 20.0, 0), "Fit the lens", _fit, 5.0, func(): return Game.at_stage("shoals", 2))
	_beams = Node3D.new()
	add_child(_beams)
	_beams.position = c + Vector3.UP * 21.4
	for k in 2:
		var b := Build.cyl(_beams, 0.6, 90.0, Build.glow(Color(1.0, 0.92, 0.65, 0.16), 2.0), Vector3(0, 0, 45.0 * (1 if k == 0 else -1)),
			Vector3(90, 0, 0), 4.0 if k == 0 else 0.6, 14)
		b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if k == 1:
			(b as MeshInstance3D).rotation_degrees.x = -90.0
	Build.light(_beams, Vector3.ZERO, Color(1.0, 0.85, 0.55), 5.0, 30.0)
	_beams.visible = false
	prop("props/prop_bench", at(26, -4), turn(180.0))
	prop("dress/anchor", at(40, -4), 30.0, 1.3, Vector3(2.2, 0.8, 1.2))
	prop("dress/rowboat", at(24, -20), 60.0)

func _light_up() -> void:
	lit = true
	(tower.find_child("lamp", true, false) as MeshInstance3D).material_override = Build.glow(Color(1.0, 0.9, 0.6), 5.0)
	_beams.visible = true

func _sands() -> void:
	var c := at(WRECK.x, WRECK.y)
	var s := solid("outlands/shipwreck", c + Vector3.UP * 1.1, turn(200.0), 1.0)
	s.name = "Wreck"
	for q in [[-36, 30, 40.0, 1.6], [48, 22, 200.0, 2.2], [-50, -36, 120.0, 1.3], [66, -18, 300.0, 1.8], [10, -40, 80.0, 1.4]]:
		var g := at(q[0], q[1], -0.4)
		prop("outlands/giant_shell", g, q[2], q[3], Vector3(4.2, 3.2, 4.2) * q[3] * 0.8,
			{"plaster_cream": [Color(0.95, 0.8, 0.72), Color(0.8, 0.86, 0.95), Color(0.95, 0.9, 0.78)][_rng.randi() % 3]})
	for k in 60:
		var a := _rng.randf_range(-70, 100)
		var b := _rng.randf_range(-95, 95)
		var g := at(a, b)
		if g.y > 0.9 or p.rim(a, b) > 0.8:
			continue
		if k % 3 == 0:
			Foliage.single(self, "coral", g - Vector3.UP * 0.2, _rng.randf_range(1.2, 3.0), _rng.randf() * TAU)
		else:
			prop("ruins/coral_spire", g - Vector3.UP * 0.4, _rng.randf() * 360.0, _rng.randf_range(0.5, 1.4), Vector3(1.2, 3.0, 1.2))
	# Whatever floats, floats up with the tide
	for q in [[-48, 24, "dress/buoy", 1.3], [-10, 30, "dress/buoy", 1.3], [18, 12, "dress/buoy", 1.3], [40, 40, "dress/buoy", 1.3],
			[-40, -40, "dress/buoy", 1.3], [-58, 40, "dress/rowboat", 1.2], [-4, -60, "dress/rowboat", 1.2],
			[70, 42, "dress/rowboat", 1.2]]:
		var g := at(q[0], q[1])
		var n := prop(q[2], g, _rng.randf() * 360.0, q[3])
		_floats.append([n, g.x, g.z, _rng.randf() * 6.0])
	var crates := [[46, -52], [49, -50]]
	for k in crates:
		prop("props/prop_crate_wood", at(k[0], k[1]), _rng.randf() * 90.0, 1.0, Vector3(1.4, 1.2, 1.4))

func _isles() -> void:
	for q in [[-88, 48], [-84, 24], [-66, 46], [26, -22], [40, -20], [-22, -82], [-8, -84], [92, 60], [76, 62], [94, 44]]:
		Foliage.single(self, "palm", at(q[0], q[1], -0.1), _rng.randf_range(0.9, 1.4), _rng.randf() * TAU)
	plant("grass_mint", 120, 0.8, 1.5, {"clear": 1.6})
	plant("bush", 40, 0.8, 1.3, {"clear": 3.0})
	prop("dress/shrine", at(-20, -82), turn(40.0), 1.3)
	prop("dress/ruin_arch", at(-16, -70), turn(90.0), 1.2)
	treasure(at(-14, -80), "credits", 120, "fr_shoals_north")
	datapad("pad_fr_shoals", at(-24, -72))
	# The Krell salvage camp on the east isle
	prop("krell/hut", at(90, 56), turn(220.0), 0.68, Vector3(5.4, 3.0, 3.6))
	prop("krell/tank", at(78, 62), 0.0, 0.6, Vector3(3.6, 4.6, 3.6))
	prop("dress/generator", at(92, 46), 60.0, 1.1, Vector3(1.9, 1.2, 1.1))
	for k in [[82, 44, 10.0], [84, 42, 50.0], [80, 45, 80.0]]:
		prop("props/prop_crate", at(k[0], k[1]), k[2], 0.9, Vector3(1.3, 1.1, 1.3))

func _people() -> void:
	prop("outlands/tree_hut", at(-86, 40), turn(140.0), 0.9, Vector3(4.0, 5.0, 4.0))
	prop("dress/fish_traps", at(-68, 28), 20.0)
	prop("dress/anchor", at(-64, 44), 80.0, 1.0)
	prop("props/prop_campfire", at(-76, 30))
	Build.light(self, at(-76, 30, 1.2), Color(1.0, 0.55, 0.22), 2.0, 10.0)
	var perrin := person("perrin", "Old Perrin", "Lighthouse keeper, technically", at(-72, 33), turn(190.0),
		w._style(Color(0.7, 0.52, 0.42), Color(0.9, 0.9, 0.88), "short", Color(0.2, 0.3, 0.45), Color(0.9, 0.85, 0.7),
		Color(0.25, 0.25, 0.3), {"beard": true, "hat": "cap"}), _talk_perrin)
	perrin.marker_check = func(): return "!" if Game.quest_stage("shoals") <= 0 and not Game.is_quest_done("shoals") else ("?" if Game.at_stage("shoals",
		4) else "")
	var tilly := person("tilly", "Tilly", "Beachcomber", at(-80, 32), turn(120.0),
		w._style(Color(0.6, 0.44, 0.34), Color(0.95, 0.75, 0.35), "bun", Color(0.95, 0.5, 0.4), Color(0.95, 0.9, 0.8),
		Color(0.35, 0.5, 0.55), {"scale": 0.82}), _talk_tilly)
	tilly.marker_check = func(): return "!" if not Game.quests.has("sea_glass") else ("?" if Game.at_stage("sea_glass", 1) else "")
	var wreck := at(WRECK.x, WRECK.y)
	var bits := [wreck + Vector3(0.6, 1.4, 0.4), at(STACK.x, STACK.y, 0.9), at(86, 50, 0.9)]
	for i in 3:
		var l := Pickup.place(self, bits[i], "lens_bit", 1, "fr_lens_%d" % i)
		if l:
			l.add_to_group("lens_piece")
			l.collected.connect(func(_q): _on_lens())
	marker("lens_piece", bits[0])
	var glass := [Vector2(-40, 20), Vector2(-12, 42), Vector2(-44, -40), Vector2(8, -68), Vector2(34, 52), Vector2(56, 56), Vector2(14, -4), Vector2(-30, -60)]
	for i in glass.size():
		var l := Pickup.place(self, at(glass[i].x, glass[i].y, 0.6), "sea_glass", 1, "fr_seaglass_%d" % i)
		if l:
			l.add_to_group("sea_glass")
			l.collected.connect(func(_q):
				if not Game.quests.has("sea_glass"):
					Game.start_quest("sea_glass")
				Game.add_quest_counter("sea_glass"))
	marker("sea_glass", at(glass[0].x, glass[0].y, 1.0))

func _foes() -> void:
	for q in [["aegis", 80, 50], ["trooper", 86, 56], ["trooper", 90, 48], ["hornet", 82, 56], ["trooper", 28, -4], ["hornet", 36, -18],
			["scrapper", 38, -8], ["trooper", -12, -76], ["aegis", -20, -72]]:
		foe(q[0], at(q[1], q[2]))
	for q in [[-82, 42, "health"], [30, -20, "health"], [-10, -80, "thorns"], [82, 60, "health"]]:
		Pickup.place(self, at(q[0], q[1], 0.7), q[2], 25 if q[2] == "health" else 6)

# ------------------------------------------------------------------ the story
func restore() -> void:
	when_near(at(-88, 37), 12.0, _arrive)
	if Game.quest_stage("shoals") >= 3 or Game.is_quest_done("shoals"):
		_light_up()
	if Game.at_stage("shoals", 3):
		_send_boss.call_deferred()

func _arrive() -> void:
	if not Game.flags.has("shoals_in"):
		Game.flags["shoals_in"] = true
		Game.start_quest("shoals")
		Game.say("Pip", "The sea just left. It just... walked off. Is it allowed to do that?")
	if w.checkpoint.distance_to(at(-80, 36)) > 60.0:
		w._set_checkpoint(at(-80, 36, 0.5), deg_to_rad(turn(180.0)))

func _on_lens() -> void:
	Game.add_xp(20)
	if not Game.quests.has("shoals"):
		Game.start_quest("shoals")
	if Game.at_stage("shoals", 1):
		Game.add_quest_counter("shoals")
		if Game.at_stage("shoals", 2):
			Game.say("Pip", "Three pieces, one lens. Up the lighthouse! How many steps can there be?")

func _fit() -> void:
	_light_up()
	Sfx.sting("item")
	FX.flash(tower.global_position + Vector3.UP * 21.4, Color(1.0, 0.92, 0.65), 12.0, 0.8)
	Game.advance_quest("shoals")
	Game.say("Pip", "It's LIT! You could see that from space! Oh. Oh dear. They could see that from the salvage camp.")
	_send_boss()

func _send_boss() -> void:
	if is_instance_valid(boss):
		return
	boss = foe("bruiser", at(26, -2), true, "THE WRECKER")
	boss.aggro_range = 60.0
	boss.max_hp *= 1.6
	boss.hp = boss.max_hp
	foe("aegis", at(22, -8)).active = true
	foe("trooper", at(38, -2)).active = true
	FX.explosion(boss.global_position + Vector3.UP, 3.0)
	boss.defeated.connect(func(_e):
		if Game.at_stage("shoals", 3):
			Game.advance_quest("shoals")
			Game.say("Pip", "He'd been putting the light out so that ships would run aground. That is a really horrible job."))

func _talk_perrin() -> void:
	if not Game.quests.has("shoals"):
		Game.start_quest("shoals")
	if Game.at_stage("shoals", 0):
		say([["Old Perrin",
			["Mind your boots, tide's about to turn. It's always about to turn. Comes in fast, goes out fast, never says sorry.",
			"I keep the lighthouse. Well. I keep a tower. Somebody smashed the lens and now it's just stairs."]],
			["Jax", "Where are the pieces?"],
			["Old Perrin", ["One's in the old wreck, and that wants the tide OUT. One's on top of the stack, and you'll only get up there when the tide's IN.", "And the Krell salvage lot have the third. They're there whatever the tide's doing, more's the pity."]]], func():
				Game.advance_quest("shoals")
				for i in 3:
					if Game.collected.has("fr_lens_%d" % i) and Game.at_stage("shoals", 1):
						Game.add_quest_counter("shoals"))
	elif Game.at_stage("shoals", 1):
		say([["Old Perrin", "Tide out for the wreck, tide in for the stack. If you're standing on sand and your feet are wet, start swimming."]])
	elif Game.at_stage("shoals", 2):
		say([["Old Perrin", "All three! Up you go, then. A hundred and forty steps. I counted them every night for thirty years. My knees counted them too."]])
	elif Game.at_stage("shoals", 3):
		say([["Old Perrin", "There's something big stamping about under my lighthouse! Give it a wallop from me!"]])
	elif Game.at_stage("shoals", 4):
		say([["Old Perrin", ["Would you look at that. Round and round she goes.",
			"There'll be boats again by the weekend. I'll have to buy a second mug. Bless you, courier."]]],
			func(): Game.advance_quest("shoals"))
	else:
		say([["Old Perrin", "Two boats last night. TWO. One of them waved."]])

func _talk_tilly() -> void:
	if not Game.quests.has("sea_glass"):
		say([["Tilly", ["I collect sea glass. The sea takes a bottle and gives you back a jewel. It takes about a hundred years, so you have to be patient. I'm NOT patient.", "There's eight good bits out on the bars today. Race you! I'm not allowed past the hut. So you'd win."]]], func(): Game.start_quest("sea_glass"))
	elif Game.at_stage("sea_glass", 1):
		say([["Tilly",
			["Eight! Look, that one's PURPLE. There's never purple! Somebody threw a purple bottle in the sea a hundred years ago and it was for ME.",
			"You can have half the money I saved. It's mostly shells. The other bit's money."]]], func(): Game.advance_quest("sea_glass"))
	elif Game.at_stage("sea_glass", 0):
		say([["Tilly", "They twinkle when the tide's out. Under the water they just sort of sulk."]])
	else:
		say([["Tilly", "I'm making a window. It's going to take all my life. I'm on the first corner."]])

func point_markers() -> void:
	_nearest("lens_piece", 0.8)
	_nearest("sea_glass", 0.8)
	if is_instance_valid(boss):
		w.markers["wrecker"] = boss

func places() -> Array:
	return [["Perrin's landing", p.world_at(-76, 36)], ["The lighthouse", p.world_at(32, -12)], ["Old wreck", p.world_at(12, 52)],
		["The stack", p.world_at(56, -58)], ["Salvage camp", p.world_at(84, 52)], ["Shrine isle", p.world_at(-16, -76)],
		["Way back", p.world_at(-112, 37)]]
