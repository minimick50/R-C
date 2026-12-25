extends Frontier
## Kaldra, west: the Boneyard. A ring that the Builders cast for the sky fell here and has lain broken-backed in the dust ever
## since, among dead Krell machines. Three keystones still work. With all of them awake the ring goes home.

const PLAN := {
	"title": "The Boneyard", "out": Vector2(-1, 0), "res": 170, "row": 52, "gate": 48.0, "gate_h": [2.6, 4.6], "from": Vector2(-150, 50),
	"base": 6.0, "rough": 8.0, "grain": 0.013,
	"zones": [
		[Vector2(-74, 2), 13.0, 4.6, 12.0], [Vector2(-10, -72), 11.0, 5.0, 10.0], [Vector2(-4, 76), 11.0, 5.0, 10.0],
		[Vector2(86, 6), 12.0, 6.0, 10.0], [Vector2(22, 0), 34.0, 3.0, 14.0],
		[Vector2(80, -78), 14.0, 6.0, 10.0], [Vector2(84, 68), 12.0, 5.0, 9.0],
	],
	"roads": [
		[Vector2(-88, 1), Vector2(-74, 2), Vector2(-44, 4), Vector2(-16, 2)],
		[Vector2(-70, -8), Vector2(-52, -44), Vector2(-14, -70), Vector2(34, -70), Vector2(70, -40), Vector2(84, 0)],
		[Vector2(-70, 12), Vector2(-48, 52), Vector2(-8, 74), Vector2(38, 72), Vector2(72, 46), Vector2(86, 14)],
	],
}
const STONES := [Vector2(-10, -72), Vector2(-4, 76), Vector2(86, 6)]
const HUB := Vector2(22, 0)
const STRIDER := Vector2(-29, -25)
## Heaps of scrap: [where, how far turned, how big]
const HEAPS := [[-54, 21, 30.0, 0.8], [-84, 22, 200.0, 0.7], [-22, 30, 80.0, 1.1], [40, 58, 10.0, 1.0], [80, -30, 140.0, 1.2], [18, -52, 300.0, 0.9],
	[-62, -58, 60.0, 1.1], [62, 78, 220.0, 1.0], [100, 34, 170.0, 0.9]]
const EYE := 38.0
const STEPS := 13                # floating stones, once round and a bit, up to the Eye

var ring: Node3D
var stones: Array = []           # [base, block, runes, field, lit]
var rocks: Array = []
var hub_field: FloatField
var up := false
var guard: Enemy
var _t := 0.0
var _eye_disc: Node3D

func bare(a: float, b: float) -> bool:
	var p := Vector2(a, b)
	return p.distance_to(HUB) < 34.0 or p.distance_to(STRIDER) < 19.0 or p.distance_to(Vector2(80, -78)) < 15.0 or p.distance_to(Vector2(84, 68)) < 11.0

func tone(a: float, b: float, _h: float, c: Color) -> Color:
	return c.lerp(Color(0.42, 0.36, 0.38), (1.0 - smoothstep(26.0, 40.0, Vector2(a, b).distance_to(HUB))) * 0.6)

func build() -> void:
	_ring()
	_keystones()
	_way_up()
	_wrecks()
	_people()
	_foes()
	RustHome.build(self, Vector2(84, 68))
	Castery.build(self, Vector2(80, -78))

func _hub() -> Vector3:
	return at(HUB.x, HUB.y)

func _ring() -> void:
	ring = Models.place(self, "outlands/builder_ring", Vector3.ZERO, 0.0, 1.0,
		{"stone_block": Color(0.42, 0.34, 0.32), "brass_gold": Color(0.66, 0.46, 0.26), "glow_rune": Color(0.35, 0.3, 0.45),
		"glow_rune:energy": 0.25})
	_lay_ring(false)
	# It is solid while it lies there
	var b := StaticBody3D.new()
	b.name = "Fallen"
	add_child(b)
	for n in ring.find_children("*", "MeshInstance3D", true, false):
		if n.name == "runes":
			continue
		var cs := CollisionShape3D.new()
		cs.shape = (n as MeshInstance3D).mesh.create_trimesh_shape()
		b.add_child(cs)
		cs.global_transform = (n as MeshInstance3D).global_transform

func _lay_ring(high: bool) -> void:
	var c := _hub()
	if high:
		ring.global_transform = Transform3D(Basis.from_euler(Vector3(deg_to_rad(74.0), 0.4, 0)), c + Vector3.UP * (EYE + 10.0))
	else:
		ring.global_transform = Transform3D(Basis.from_euler(Vector3(deg_to_rad(83.0), deg_to_rad(20.0), deg_to_rad(5.0))), c + Vector3.UP * 1.3)

func _glow_ring(on: bool) -> void:
	(ring.find_child("runes", true, false) as MeshInstance3D).material_override = Build.glow(Color(0.75, 0.55, 1.0), 3.2) if on else null

func _keystones() -> void:
	var tone_ := {"stone_block": Color(0.17, 0.145, 0.15), "brass_gold": Color(0.62, 0.42, 0.24)}
	for i in STONES.size():
		var c := at(STONES[i].x, STONES[i].y)
		prop("devices/anchor", c, 0.0, 1.0, Vector3(4.4, 0.8, 4.4), tone_)
		var block := Models.place(self, "devices/anchor_block", c + Vector3.UP * 1.75, 0.0, 1.0, tone_)
		block.rotation_degrees = Vector3(12, 30, 8)
		var runes := block.find_child("runes", true, false) as MeshInstance3D
		runes.material_override = Build.mat(Color(0.3, 0.25, 0.35), 0.5)
		var field := FloatField.make(self, c, 9.0, 22.0, false)
		var idx := i
		stones.append([c, block, runes, field, false])
		Knock.make(self, c + Vector3.UP * 1.7, 1.7, func(): _wake(idx),
			{"only": "hammer", "hint": "It's dozing. A tap with the hammer ought to wake it. A LARGE tap."})
		# What can be reached while the field is on
		for k in 3:
			var a := k * TAU / 3.0 + i
			treasure(c + Vector3(cos(a) * 4.0, 5.0 + k * 3.0, sin(a) * 4.0), "credits", 20, "fr_bone_float_%d_%d" % [i, k])
	marker("keystone", stones[0][0] + Vector3.UP * 4.0)

func _way_up() -> void:
	var c := _hub()
	hub_field = FloatField.make(self, c, 21.0, EYE + 8.0, false)
	for i in STEPS:
		var a := (0.5 + i * 0.086) * TAU
		var out := lerpf(14.5, 8.4, i / (STEPS - 1.0))
		var spot := c + Vector3(cos(a) * out, 2.0 + i * 2.85, sin(a) * out)
		var r := AnimatableBody3D.new()
		r.sync_to_physics = false
		add_child(r)
		var size: float = [3.3, 2.9, 3.1][i % 3]
		r.rotation.y = -a + _rng.randf_range(-0.3, 0.3)
		var m := Models.place(r, "ruins/block", Vector3(0, -0.81 * size * 0.27, 0), 0.0, Vector3(size * 0.56, size * 0.27, size * 0.62),
			{"glyph_stone": Color(0.50, 0.39, 0.34)})
		m.name = "Block"
		Build.torus(r, size * 0.52, size * 0.56, Build.glow(Color(0.75, 0.55, 1.0), 1.6), Vector3(0, -size * 0.25, 0))
		var cs := CollisionShape3D.new()
		var slab := BoxShape3D.new()
		slab.size = Vector3(size * 1.5, size * 0.42, size * 1.22)
		cs.shape = slab
		cs.position.y = -size * 0.21
		r.add_child(cs)
		rocks.append([r, spot, a])
	# The Eye itself: a disc of brass with a cold lamp in it
	var top := StaticBody3D.new()
	add_child(top)
	top.global_position = c + Vector3.UP * EYE
	Build.cyl(top, 5.6, 0.7, Build.mat(Color(0.66, 0.46, 0.26), 0.35, 0.85), Vector3(0, -0.35, 0), Vector3.ZERO, 5.2, 32)
	Build.cyl(top, 4.2, 1.6, Build.mat(Color(0.42, 0.34, 0.32), 0.85, 0.0, 0.0, "masonry"), Vector3(0, -1.4, 0), Vector3.ZERO, 2.0, 16)
	Build.torus(top, 5.0, 5.5, Build.glow(Color(0.75, 0.55, 1.0), 1.6), Vector3(0, 0.02, 0))
	Build.collider_cyl(top, 5.5, 0.7, Vector3(0, -0.35, 0))
	Build.sphere(top, 1.0, Build.mat(Color(0.3, 0.26, 0.4), 0.15, 0.3), Vector3(0, 1.7, 0))
	Build.torus(top, 1.2, 1.45, Build.mat(Color(0.66, 0.46, 0.26), 0.35, 0.85), Vector3(0, 1.7, 0), Vector3(70, 0, 20))
	Build.collider_cyl(top, 1.1, 2.6, Vector3(0, 1.3, 0))
	top.name = "Eye"
	_eye_disc = top
	marker("sky_eye", c + Vector3.UP * (EYE + 2.6))
	Interactable.create(top, Vector3(0, 1.4, 0), "Wake the Eye", _wake_eye, 3.4, func(): return Game.at_stage("boneyard", 2))
	_show_way(false)

func _show_way(on: bool) -> void:
	hub_field.set_active(on)
	_eye_disc.visible = on
	for c in _eye_disc.find_children("*", "CollisionShape3D", true, false):
		(c as CollisionShape3D).set_deferred("disabled", not on)
	for r in rocks:
		(r[0] as Node3D).visible = on
		for c in (r[0] as Node3D).find_children("*", "CollisionShape3D", true, false):
			(c as CollisionShape3D).set_deferred("disabled", not on)
	var fallen := get_node_or_null("Fallen") as StaticBody3D
	if fallen:
		fallen.collision_layer = 0 if on else 1

func tick(delta: float) -> void:
	_t += delta
	for i in stones.size():
		var s: Array = stones[i]
		var block: Node3D = s[1]
		var goal: float = s[0].y + (5.2 + sin(_t * 1.4 + i) * 0.3 if s[4] else 1.75)
		block.global_position.y = lerpf(block.global_position.y, goal, clampf(delta * 1.8, 0.0, 1.0))
		if s[4]:
			block.rotate_y(delta * 0.8)
	if up:
		ring.rotate_object_local(Vector3.BACK, delta * 0.06)

func _physics_process(_delta: float) -> void:
	if not up:
		return
	for i in rocks.size():
		var r: Array = rocks[i]
		var p0: Vector3 = r[1]
		(r[0] as AnimatableBody3D).global_position = p0 + Vector3(0, sin(_t * 0.8 + i * 1.3) * 0.35, 0)

func _wrecks() -> void:
	# Machines that came for the brass and never left
	var rust := {"paint_krell": Color(0.5, 0.33, 0.2), "paint_body": Color(0.5, 0.33, 0.2), "paint_hull": Color(0.46, 0.32, 0.22),
		"paint_yellow": Color(0.5, 0.34, 0.2), "glow_eye": Color(0.1, 0.08, 0.08)}
	# The biggest of them walked on four legs. It lies where it fell, and there is room under its knees
	var bones := {"paint_krell": Color(0.52, 0.34, 0.17), "plates_steel": Color(0.36, 0.29, 0.26), "rust_pipe": Color(0.33, 0.24, 0.19),
		"iron_cast": Color(0.22, 0.19, 0.19)}
	var strider := solid("wrecks/strider", at(STRIDER.x, STRIDER.y, -0.35), turn(24.0), 1.0, bones)
	Build.light(strider, Vector3(-1.4, 4.2, 1.0), Color(1.0, 0.5, 0.2), 2.4, 9.0)
	treasure(strider.to_global(Vector3(-1.2, 3.1, 1.6)), "credits", 90, "fr_bone_strider")
	for k in HEAPS.size():
		var h: Array = HEAPS[k]
		var heap := solid("wrecks/scrap_a" if k % 2 else "wrecks/scrap_b", at(h[0], h[1], -0.15), turn(h[2]), h[3], bones)
		heap.name = "Scrap"
	# An Excavator on its side in the dust, one track in the air
	var digger := StaticBody3D.new()
	add_child(digger)
	digger.position = at(58, 40, 0.55)
	digger.rotation_degrees = Vector3(-6.0, turn(200.0), -34.0)
	var parts := Boss.assemble(digger, rust)
	(parts["drill"] as Node3D).rotation_degrees = Vector3(14.0, 0.0, 50.0)
	Build.collider_box(digger, Vector3(6.6, 2.4, 6.0), Vector3(0, 1.2, 0))
	Build.collider_box(digger, Vector3(3.8, 3.0, 4.6), Vector3(0, 3.6, 0))
	for q in [["krell/dropship", -30, 40, 120.0, -1.2, 16.0, 1.1], ["krell/dropship", 60, -62, 300.0, -0.8, -12.0, 1.0],
			["krell/tower", 100, -40, 60.0, -3.0, 24.0, 0.8]]:
		var n := prop(q[0], at(q[1], q[2], q[4]), turn(q[3]), q[6], Vector3(6.0, 4.4, 7.0), rust)
		n.rotation_degrees.z = q[5]
		n.rotation_degrees.x = float(q[5]) * 0.4
	for q in [[-56, 16, 70.0], [-34, -6, 10.0], [40, -48, 200.0], [66, 24, 150.0], [-20, 56, 40.0], [10, -56, 0.0], [50, 54, 250.0],
			[92, -18, 90.0], [-72, -28, 20.0]]:
		solid(["krell/tank", "dress/hover_truck", "dress/wreck_pod", "dress/pipe_stack", "dress/cable_reel"][_rng.randi() % 5],
			at(q[0], q[1], -0.4), q[2], 1.1, rust).rotation_degrees.z = _rng.randf_range(-16, 16)
	for q in [[-10, -46, 1.6], [66, -10, 2.0], [6, 48, 1.4], [-49, 30, 1.7]]:
		prop("ruins/colossus_head", at(q[0], q[1], -1.6), _rng.randf() * 360.0, q[2], Vector3(4.0, 4.6, 4.0) * float(q[2]) * 0.8,
			{"glyph_stone": Color(0.52, 0.42, 0.36)})
	for k in 14:
		var a := k * TAU / 14.0
		var g := at(HUB.x + cos(a) * 38.0, HUB.y + sin(a) * 38.0)
		if road_distance(Vector2(g.x, g.z)) < 5.0:
			continue
		prop("ruins/forge_pillar" if k % 3 else "ruins/forge_pillar_broken", g - Vector3.UP * 0.3, _rng.randf() * 360.0,
			_rng.randf_range(0.8, 1.2), Vector3(1.8, 6.0, 1.8))
	plant("copperleaf", 70, 0.8, 1.6, {"solid": [0.35, 5.0], "clear": 5.0, "zone": 4.0})
	plant("grass_dry", 160, 0.8, 1.6, {"clear": 2.0})
	plant("rock_bare", 60, 0.8, 2.8, {"clear": 4.0, "zone": 3.0, "tint": Color(0.8, 0.58, 0.5)})
	datapad("pad_fr_bone", at(-40, -16))
	treasure(at(98, 14), "credits", 120, "fr_bone_back")

func _people() -> void:
	prop("props/prop_tent", at(-82, 10), turn(130.0), 1.1, Vector3(2.8, 1.6, 3.4))
	prop("dress/hover_truck", at(-80, -8), turn(60.0), 1.1, Vector3(2.4, 1.6, 3.6))
	prop("props/prop_campfire", at(-74, 8))
	Build.light(self, at(-74, 8, 1.2), Color(1.0, 0.55, 0.22), 2.2, 11.0)
	prop("dress/cable_reel", at(-68, 10), 30.0, 1.0)
	for k in 5:
		Build.sphere(self, 0.35, Build.mat(Color(0.7, 0.5, 0.28), 0.35, 0.8), at(-77 + k * 0.8, 12 + (k % 2) * 0.7, 0.3))
	var dig := person("dig", "Dig", "Picks things up", at(-71, 5), turn(180.0),
		w._style(Color(0.6, 0.42, 0.24), Color(0.3, 0.32, 0.36), Color(0.3, 0.26, 0.24), {"hat": "goggles", "scale": 1.16}), _talk_dig)
	dig.marker_check = func(): return "!" if Game.quest_stage("boneyard") <= 0 and not Game.is_quest_done("boneyard") else ("?" if Game.at_stage("boneyard",
		4) else "")
	var tick_ := person("bolt", "Little Bolt", "Dig's apprentice", at(-76, 11), turn(150.0),
		w._style(Color(0.4, 0.5, 0.55), Color(0.7, 0.55, 0.3), Color(0.3, 0.28, 0.3), {"scale": 0.76, "hat": "cap"}), _talk_bolt)
	tick_.marker_check = func(): return "!" if not Game.quests.has("lost_gears") else ("?" if Game.at_stage("lost_gears", 1) else "")
	var spots := [Vector2(-46, -28), Vector2(54, 46), Vector2(-34, 46), Vector2(64, -56), Vector2(4, 12), Vector2(98, -34)]
	for i in spots.size():
		var l := Pickup.place(self, at(spots[i].x, spots[i].y, 1.0), "gear", 1, "fr_gear_%d" % i)
		if l:
			l.add_to_group("lost_gear")
			l.collected.connect(func(_q):
				if not Game.quests.has("lost_gears"):
					Game.start_quest("lost_gears")
				Game.add_quest_counter("lost_gears"))
	marker("lost_gear", at(spots[0].x, spots[0].y, 1.5))

func _foes() -> void:
	for q in [["golem", -16, -66], ["scrapper", -4, -78], ["scrapper", -14, -80], ["golem", -10, 70], ["trooper", 4, 80],
			["hornet", -2, 84], ["golem", 80, 0], ["trooper", 92, 10], ["bruiser", 88, -8], ["scrapper", -46, 46], ["trooper", 40, -66],
			["hornet", 60, 50], ["scrapper", 28, 70], ["aegis", 66, -40]]:
		foe(q[0], at(q[1], q[2]))
	for q in [[-20, -76, "health"], [6, 72, "health"], [90, 14, "health"], [-50, -40, "thorns"], [36, 76, "thorns"]]:
		Pickup.place(self, at(q[0], q[1], 0.7), q[2], 25 if q[2] == "health" else 6)

# ------------------------------------------------------------------ the story
func restore() -> void:
	when_near(at(-86, 1), 12.0, _arrive)
	for i in stones.size():
		if Game.flags.has("keystone_%d" % i):
			_light(i)
	if Game.quest_stage("boneyard") >= 2 or Game.is_quest_done("boneyard"):
		for i in stones.size():
			_light(i)
		up = true
		_lay_ring(true)
		_glow_ring(true)
		_show_way(true)
	if Game.at_stage("boneyard", 3):
		_send_guard.call_deferred()

func _arrive() -> void:
	if not Game.flags.has("bone_in"):
		Game.flags["bone_in"] = true
		Game.start_quest("boneyard")
		Game.say("Pip", "It's a graveyard. For machines. I'd like to hold your hand, please.")
	if w.checkpoint.distance_to(at(-80, 2)) > 60.0:
		w._set_checkpoint(at(-80, 2, 0.5), deg_to_rad(turn(180.0)))

func _light(i: int) -> void:
	stones[i][4] = true
	(stones[i][2] as MeshInstance3D).material_override = Build.glow(Color(0.75, 0.55, 1.0), 3.0)
	(stones[i][3] as FloatField).set_active(true)

func _wake(i: int) -> void:
	if stones[i][4]:
		return
	Game.flags["keystone_%d" % i] = true
	_light(i)
	Sfx.play_at("crystal", stones[i][0], 3.0, 0.5)
	FX.ring(stones[i][0] + Vector3.UP * 0.4, Color(0.75, 0.55, 1.0), 12.0, 0.8)
	if not Game.quests.has("boneyard"):
		Game.start_quest("boneyard")
	if Game.at_stage("boneyard", 1):
		Game.add_quest_counter("boneyard")
		if Game.at_stage("boneyard", 2):
			_raise()
			return
	if not Game.flags.has("float_hint"):
		Game.flags["float_hint"] = true
		Game.say("Pip", "Ooh. Ooh, I weigh NOTHING. Jump, Jax! Jump and just... keep going!")

## The ring goes home.
func _raise() -> void:
	up = true
	Game.say("Pip", "Jax. Jax. Look at the ring. LOOK AT THE RING.")
	Sfx.play("engine", 4.0, 0.25)
	Sfx.sting("victory")
	FX.shake_near(w.player.global_position, 1.2)
	_glow_ring(true)
	var from := ring.global_transform
	_lay_ring(true)
	var to := ring.global_transform
	ring.global_transform = from
	for k in 10:
		var a := k * TAU / 10.0
		FX.dust(_hub() + Vector3(cos(a) * 24.0, 0.6, sin(a) * 24.0), 8, 2.2, Color(0.8, 0.65, 0.5, 0.7), 5.0)
	var t := create_tween()
	t.tween_method(func(k: float): ring.global_transform = from.interpolate_with(to, k), 0.0, 1.0, 7.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.parallel().tween_callback(func(): _show_way(true)).set_delay(3.0)

func _wake_eye() -> void:
	Sfx.sting("item")
	FX.flash(_hub() + Vector3.UP * (EYE + 1.7), Color(0.8, 0.6, 1.0), 9.0, 0.8)
	FX.beam(_hub() + Vector3.UP * (EYE + 1.7), _hub() + Vector3.UP * 180.0, Color(0.8, 0.6, 1.0), 1.4, 1.6)
	Game.advance_quest("boneyard")
	Game.say("Pip", "It said 'thank you'. In Builder. Then it said 'look out below'. Look out below WHAT?")
	_send_guard()

func _send_guard() -> void:
	if is_instance_valid(guard):
		return
	var pos := at(HUB.x - 16.0, HUB.y + 4.0)
	guard = foe("golem", pos, true, "THE LAST GUARD")
	guard.aggro_range = 60.0
	guard.max_hp *= 1.5
	guard.hp = guard.max_hp
	guard.scale = Vector3.ONE * 1.35
	FX.explosion(pos + Vector3.UP, 4.0)
	guard.defeated.connect(func(_e):
		if Game.at_stage("boneyard", 3):
			Game.advance_quest("boneyard")
			Game.say("Pip", "It was guarding a ring nobody could move. For nine thousand years. It can have a rest now."))

func _talk_dig() -> void:
	if not Game.quests.has("boneyard"):
		Game.start_quest("boneyard")
	if Game.at_stage("boneyard", 0):
		say([["Dig", ["Mind where you tread. Everything here's sharp, or rusty, or both. I like it.",
			"See the big ring? Fell out of the sky before there were people. The Krell came to cut it up for the brass. Didn't go well for 'em."]],
			["Jax", "What does it do?"],
			["Dig", ["Lies there. But there's three keystones round the edge that hum when it rains, and it never rains. I reckon they're holding it DOWN.", "Give each one a smack. If I'm wrong, we'll have a very flat Boneyard."]]], func():
				Game.advance_quest("boneyard")
				for s in stones:
					if s[4] and Game.at_stage("boneyard", 1):
						Game.add_quest_counter("boneyard")
				if Game.at_stage("boneyard", 2) and not up:
					_raise())
	elif Game.at_stage("boneyard", 1):
		say([["Dig", "North, south, and one right at the back. When a stone's awake, everything near it goes floaty. I lost a sandwich that way."]])
	elif Game.at_stage("boneyard", 2):
		say([["Dig", "It's UP. It's just UP THERE. And there's stones going round and round to the top of it. I'd come with you, but I'm full of common sense."]])
	elif Game.at_stage("boneyard", 3):
		say([["Dig", "Something's got up in the middle of the yard! Something with FISTS!"]])
	elif Game.at_stage("boneyard", 4):
		say([["Dig", ["Thirty years I've been selling bits of this place. And all it wanted was to go home.",
			"Take this. No, take it. I can't sell anything today. I just want to look at that."]]], func(): Game.advance_quest("boneyard"))
	else:
		say([["Dig", "People come to look at it now. I charge 'em nothing. Don't tell anyone, it'd ruin me."]])

func _talk_bolt() -> void:
	if not Game.quests.has("lost_gears"):
		say([["Little Bolt", ["I'm building a walker! A nice one. It doesn't shoot, it just goes for walks.",
			"It needs six good gears. They're in the wrecks, but Dig says I'm not allowed in the wrecks till I'm taller than one."]]],
			func(): Game.start_quest("lost_gears"))
	elif Game.at_stage("lost_gears", 1):
		say([["Little Bolt", ["Six! And they all FIT! Watch, watch. It... it did a step! That's one more step than yesterday!",
			"I'm calling it Jax. It keeps bumping into things."]]], func(): Game.advance_quest("lost_gears"))
	elif Game.at_stage("lost_gears", 0):
		say([["Little Bolt", "Look near the big dead diggers. And the upside-down ships. Gears are the round ones."]])
	else:
		say([["Little Bolt", "Jax did four steps and fell in the campfire. We're both very proud."]])

func point_markers() -> void:
	for s in stones:
		if not s[4]:
			w.markers["keystone"].global_position = s[0] + Vector3.UP * 4.5
			break
	_nearest("lost_gear")
	if is_instance_valid(guard):
		w.markers["last_guard"] = guard

func places() -> Array:
	return [["Dig's camp", p.world_at(-74, 4)], ["The Fallen Ring", p.world_at(22, 0)], ["Keystone", p.world_at(-10, -72)],
		["Keystone ", p.world_at(-4, 76)], ["Keystone  ", p.world_at(86, 6)], ["Way back", p.world_at(-112, 1)]]
