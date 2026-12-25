extends Frontier
## Farthing, south: the Night Mail. A railway round a deep valley, with a train that Jax can ride, on the roof for choice. Once the
## signals are green he can catch the mailbags that hang out over the line, the way the old mail trains did.

const PLAN := {
	"title": "The Night Mail Line", "out": Vector2(0, 1), "res": 170, "row": 18, "gate": -30.0, "gate_h": [2.2, 4.0], "from": Vector2(-20, 112),
	"base": 6.0, "rough": 9.0, "grain": 0.012,
	"zones": [
		[Vector2(-78, 0), 13.0, 5.0, 10.0], [Vector2(84, 4), 13.0, 5.0, 12.0], [Vector2(6, 15), 14.0, 5.0, 10.0],
	],
	"roads": [
		[Vector2(-92, 0), Vector2(-78, 0), Vector2(-66, 0)],
		[Vector2(-74, -12), Vector2(-60, -52), Vector2(-26, -82), Vector2(20, -90), Vector2(62, -72)],
		[Vector2(-74, 12), Vector2(-62, 56), Vector2(-26, 86), Vector2(18, 92)],
		[Vector2(-50, 0), Vector2(-24, -8), Vector2(6, 2), Vector2(34, -6), Vector2(52, 2)],
	],
}
## The line, all of it at the height of the stations; the ground comes up to it, or drops away under it
const LINE := [Vector2(-62, 0), Vector2(-60, -28), Vector2(-40, -58), Vector2(-4, -70), Vector2(34, -66), Vector2(60, -42), Vector2(70, -8),
	Vector2(68, 26), Vector2(48, 56), Vector2(14, 72), Vector2(-24, 66), Vector2(-52, 38)]
const DECK := 5.4
const SIGNALS := [4, 8, 10]      # by which points of the line they stand
const BAGS := [0.10, 0.22, 0.47, 0.70, 0.88]
const OFFICE := Vector2(6, 15)
const RAVINES := [[Vector2(18, -74), 22.0], [Vector2(34, 66), 20.0]]

var train: Train
var signals: Array = []          # [lamp, green, place]
var hooks: Array = []            # [bag, taken]
var robber: Enemy

static func _off_line(q: Vector2) -> float:
	var best := 1e9
	for i in LINE.size():
		var a: Vector2 = LINE[i]
		var b: Vector2 = LINE[(i + 1) % LINE.size()]
		var ab := b - a
		best = minf(best, q.distance_to(a + ab * clampf((q - a).dot(ab) / ab.length_squared(), 0.0, 1.0)))
	return best

static func shape(a: float, b: float, h: float) -> float:
	var q := Vector2(a, b)
	h = maxf(h, 1.0)
	h = lerpf(DECK - 0.25, h, smoothstep(5.0, 15.0, _off_line(q)))
	for r in RAVINES:
		# Steep enough to need a bridge, not too steep to walk out of
		h = minf(h, lerpf(-3.6, h, smoothstep(5.0, r[1], absf(q.x - (r[0] as Vector2).x) + maxf(0.0, absf(q.y - (r[0] as Vector2).y) - 16.0) * 1.2)))
	return h

func bare(a: float, b: float) -> bool:
	return _off_line(Vector2(a, b)) < 8.5 or Vector2(a, b).distance_to(OFFICE) < 16.0

func tone(a: float, b: float, _h: float, c: Color) -> Color:
	return c.lerp(Color(0.44, 0.39, 0.35), (1.0 - smoothstep(2.2, 5.0, _off_line(Vector2(a, b)))) * 0.7)

func build() -> void:
	_line()
	_stations()
	_signals()
	_bags()
	_wilds()
	_people()
	_foes()

func _line() -> void:
	var pts := []
	for q in LINE:
		var x := p.world_at(q.x, q.y)
		pts.append(Vector3(x.x, DECK, x.y))
	train = Train.make(self, pts, 4)
	# It stands with its middle coach by the platform
	var home := train.curve.get_closest_offset(at(-62, 0) * Vector3(1, 0, 1) + Vector3.UP * DECK)
	var far := train.curve.get_closest_offset(at(70, 4) * Vector3(1, 0, 1) + Vector3.UP * DECK)
	train.stops = [fposmod(home + 18.0, train.length), fposmod(far + 18.0, train.length)]
	train.s = train.stops[0]
	train._next = 1
	train._place()
	train.stopped.connect(_stopped)

func _platform(c: Vector2, side: float, title: String) -> void:
	# A plank platform along the line, a canopy, a clock and a bench
	var off := train.curve.get_closest_offset(at(c.x, c.y) * Vector3(1, 0, 1) + Vector3.UP * DECK)
	var pts := []
	for k in 7:
		var d := off + (k - 3) * 5.0
		var f := train.way(d)
		pts.append(train.point(d) + f.cross(Vector3.UP).normalized() * 3.55 * side + Vector3.UP * 1.0)
	Timber.walk(self, pts, 3.4, {"rope": false, "posts": true, "wood": Color(0.5, 0.36, 0.24)})
	var mid: Vector3 = pts[3]
	var f := train.way(off)
	var out := f.cross(Vector3.UP).normalized() * side
	var yaw := rad_to_deg(atan2(-out.x, -out.z))
	# Steps up from the ground, at both ends
	for e in [0, 6]:
		var foot: Vector3 = pts[e] + out * 6.4
		foot.y = Terrain.height_at(foot.x, foot.z) + 0.05
		Timber.walk(self, [foot, pts[e] + out * 1.2 + Vector3.UP * 0.02], 2.4, {"rope": false})
	for k in [-1.0, 1.0]:
		var foot: Vector3 = mid + f * 6.0 * k + out * 1.1
		Build.cyl(self, 0.13, 4.2, Build.mat(Color(0.2, 0.3, 0.32), 0.5, 0.4), foot + Vector3.UP * 2.0, Vector3.ZERO, 0.1, 8)
	var roof := Build.box(self, Vector3(14.6, 0.16, 4.4), Build.mat(Color(0.6, 0.18, 0.16), 0.6), mid + out * 0.9 + Vector3.UP * 4.2, Vector3(5, yaw, 0))
	roof.name = "Canopy"
	Build.box(self, Vector3(14.8, 0.4, 0.12), Build.mat(Color(0.93, 0.87, 0.74), 0.8), mid - out * 1.3 + Vector3.UP * 4.2, Vector3(0, yaw, 0))
	Build.label(self, title, mid - out * 1.42 + Vector3.UP * 4.75, Color(1.0, 0.92, 0.75), 60)
	for k in [-1.0, 1.0]:
		prop("props/prop_bench", mid + f * 3.4 * k + out * 1.0, yaw)
		prop("props/lamp_street", mid + f * 13.0 * k + out * 1.3 - Vector3.UP * 0.1, yaw)
		Build.light(self, mid + f * 6.0 * k + Vector3.UP * 3.6, Color(1.0, 0.8, 0.5), 1.8, 11.0)
	prop("dress/parcel_heap", mid + f * 8.5 + out * 0.6, yaw, 0.8)

func _stations() -> void:
	_platform(Vector2(-62, 0), 1.0, "FARTHING HALT")
	_platform(Vector2(70, 4), 1.0, "FAR SORTING")
	prop("post/hatch", at(-84, 10), turn(140.0), 1.1, Vector3(3.0, 3.0, 2.0))
	prop("dress/postbox", at(-77, 5), turn(180.0), 1.2)
	prop("dress/hover_truck", at(-88, -10), turn(70.0), 1.1, Vector3(2.4, 1.6, 3.6))
	marker("train", train.cars[0].global_position + Vector3.UP * 5.0)
	marker("far_station", at(84, 4, 4.0))
	# The far sorting shed: a stack of everything that never got sent on
	for q in [[94, -10, 30.0, 1.3], [98, 0, 0.0, 1.6], [96, 14, 70.0, 1.4], [90, 20, 10.0, 1.0], [88, -18, 45.0, 1.1]]:
		prop("dress/parcel_heap", at(q[0], q[1]), q[2], q[3] * 1.3, Vector3(3.0, 2.4, 3.0) * float(q[3]))
	prop("clock_tower", at(100, 8), turn(180.0), 0.55, Vector3(3.4, 8.0, 3.4))

func _signals() -> void:
	for i in SIGNALS.size():
		var q: Vector2 = LINE[SIGNALS[i]]
		var off := train.curve.get_closest_offset(at(q.x, q.y) * Vector3(1, 0, 1) + Vector3.UP * DECK)
		var c := train.point(off)
		var out := train.way(off).cross(Vector3.UP).normalized() * (-1.0 if i == 1 else 1.0)
		var foot := c + out * 3.6
		foot.y = Terrain.height_at(foot.x, foot.z)
		if foot.y < DECK - 2.0:
			foot = c + out * 2.4
			foot.y = c.y
		Build.cyl(self, 0.14, 6.4, Build.mat(Color(0.9, 0.87, 0.8), 0.6), foot + Vector3.UP * 3.2, Vector3.ZERO, 0.1, 8)
		var arm := Node3D.new()
		add_child(arm)
		arm.global_position = foot + Vector3.UP * 5.9
		arm.rotation.y = atan2(-out.z, out.x)
		Build.box(arm, Vector3(2.0, 0.34, 0.08), Build.mat(Color(0.85, 0.2, 0.16), 0.5), Vector3(-0.9, 0, 0))
		Build.box(arm, Vector3(0.22, 0.35, 0.09), Build.mat(Color(0.95, 0.92, 0.85), 0.5), Vector3(-1.5, 0, 0))
		var lamp := Build.sphere(self, 0.26, Build.glow(Color(1.0, 0.25, 0.18), 3.5), foot + Vector3(0, 5.3, 0))
		var light := Build.light(self, foot + Vector3.UP * 5.3 + out * 0.6, Color(1.0, 0.3, 0.2), 1.6, 9.0)
		var box := Build.box(self, Vector3(0.9, 1.1, 0.7), Build.mat(Color(0.25, 0.35, 0.38), 0.4, 0.4),
			foot + out * 0.9 + Vector3.UP * 0.55, Vector3(0, rad_to_deg(arm.rotation.y), 0))
		box.name = "Frame%d" % i
		var lever := Build.box(self, Vector3(0.12, 1.2, 0.12), Build.mat(Color(0.85, 0.2, 0.16), 0.4, 0.4),
			foot + out * 0.9 + Vector3.UP * 1.5, Vector3(0, 0, 32))
		var idx := i
		Knock.make(self, foot + out * 0.9 + Vector3.UP * 1.1, 1.1, func(): _green(idx),
			{"only": "hammer", "hint": "The signal's jammed. Give the lever a wallop with the hammer."})
		signals.append([lamp, false, foot + Vector3.UP * 3.0, arm, light, lever])
	marker("signal", signals[0][2] + Vector3.UP * 4.0)

func _bags() -> void:
	# An old mail crane: the bag hangs over the line, just above head height for somebody on a roof
	for i in BAGS.size():
		var off: float = train.stops[0] + train.length * BAGS[i]
		var c := train.point(off)
		var out := train.way(off).cross(Vector3.UP).normalized() * (1.0 if i % 2 else -1.0)
		var foot := c + out * 2.9
		var g := minf(Terrain.height_at(foot.x, foot.z), c.y)
		var iron := Build.mat(Color(0.2, 0.3, 0.32), 0.5, 0.5)
		var up := c.y + 6.9
		Build.cyl(self, 0.16, up - g, iron, Vector3(foot.x, (up + g) * 0.5, foot.z), Vector3.ZERO, 0.12, 8)
		Timber._shapes()
		Timber._batch(self, Timber._stick, [Timber._between(Vector3(foot.x, up - 0.1, foot.z), Vector3(c.x, up - 0.1, c.z), 0.14),
			Timber._between(Vector3(foot.x, up - 1.4, foot.z), Vector3(foot.x, up - 0.1, foot.z) - out * 1.5, 0.09)], iron)
		var bag := Node3D.new()
		add_child(bag)
		bag.global_position = Vector3(c.x, up - 1.1, c.z)
		Build.sphere(bag, 0.52, Build.mat(Color(0.62, 0.5, 0.34), 0.95, 0.0, 0.0, "canvas"), Vector3(0, -0.1, 0), Vector3(0.9, 1.25, 0.8), 14)
		Build.cyl(bag, 0.2, 0.35, Build.mat(Color(0.62, 0.5, 0.34), 0.95), Vector3(0, 0.62, 0), Vector3.ZERO, 0.1, 10)
		Build.box(bag, Vector3(0.5, 0.34, 0.06), Build.mat(Color(0.8, 0.2, 0.17), 0.7), Vector3(0, -0.05, 0.4))
		Build.light(bag, Vector3(0, -0.6, 0), Color(1.0, 0.8, 0.5), 1.0, 6.0)
		hooks.append([bag, false])
	marker("mailbag", hooks[0][0].global_position)

func tick(_delta: float) -> void:
	var j: Vector3 = w.player.global_position + Vector3.UP * 1.0
	for i in hooks.size():
		var b := hooks[i][0] as Node3D
		if hooks[i][1]:
			continue
		b.rotation.x = sin(Time.get_ticks_msec() * 0.0018 + i) * 0.16
		if b.global_position.distance_to(j) < 1.75:
			_take(i)
	w.markers["train"].global_position = train.cars[2].global_position + Vector3.UP * 5.0

func _wilds() -> void:
	plant("canopy", 60, 0.45, 0.75, {"solid": [0.8, 8.0], "clear": 5.0, "zone": 3.0})
	plant("grass", 320, 0.7, 1.5, {"clear": 2.0})
	plant("flower", 120, 0.8, 1.4, {"clear": 2.2})
	plant("bush", 80, 0.8, 1.6, {"clear": 3.5})
	plant("rock", 50, 0.8, 2.6, {"clear": 4.0, "zone": 2.0})
	# Down in the middle of the ring: the old parcel road, and a village of post boxes that nobody empties
	_office()
	for k in 9:
		var a := (k + 0.5) * TAU / 9.0
		var g := at(OFFICE.x + cos(a) * 13.6, OFFICE.y + sin(a) * 13.6)
		if road_distance(Vector2(g.x, g.z)) < 2.6:
			continue
		prop("post_box" if k % 3 == 0 else "dress/postbox", g, rad_to_deg(-a) + 90.0,
			1.2, Vector3(1.0, 1.8, 1.0))
	for q in [[-30, 24, 0.0], [30, 26, 60.0], [-22, -34, 20.0], [40, -26, 100.0]]:
		prop("dress/parcel_heap", at(q[0], q[1]), q[2], 1.3, Vector3(2.6, 2.0, 2.6))
	datapad("pad_fr_mail", at(12, 6))
	treasure(at(6, 30), "credits", 90, "fr_mail_ring")
	treasure(at(18, -80, 0.3), "credits", 120, "fr_mail_gorge")
	treasure(at(34, 80, 0.3), "credits", 120, "fr_mail_gorge2")

## The first post office on Farthing: a dome on ten columns, a floor with a map in it, and pigeonholes for a town that moved away.
func _office() -> void:
	var c := at(OFFICE.x, OFFICE.y, 0.55)
	var b := StaticBody3D.new()
	b.name = "OldOffice"
	add_child(b)
	b.position = c
	var stone := Build.mat(Color(0.8, 0.72, 0.58), 0.75, 0.0, 0.0, "slabs")
	for k in 2:
		var r := 9.6 + k * 0.7
		Build.cyl(b, r, 1.2, stone, Vector3(0, -0.6 - k * 0.28, 0), Vector3.ZERO, r, 48)
		Build.collider_cyl(b, r, 1.2, Vector3(0, -0.6 - k * 0.28, 0))
	StarFloor.arena(b, Vector3(0, 0.01, 0), 9.3, Build.mat(Color(0.88, 0.8, 0.66), 0.55, 0.0, 0.0, "stone"),
		Build.mat(Color(0.24, 0.32, 0.46), 0.5, 0.0, 0.0, "stone"),
		Build.mat(Color(0.86, 0.66, 0.32), 0.3, 0.9), Color(1.0, 0.85, 0.55), {"motif": "atlas", "salt": 12, "inner": 2.6})
	for k in 10:
		var a := k * TAU / 10.0
		var q := Vector3(cos(a), 0, sin(a)) * 8.1
		Models.place(b, "post/pillar", q, 90.0 - rad_to_deg(a), Vector3(0.8, 0.74, 0.8))
		Build.collider_cyl(b, 0.66, 5.2, q + Vector3(0, 2.6, 0))
	Models.place(b, "post/rotunda", Vector3(0, 5.18, 0), 0.0, 0.9)
	for k in 5:
		var a := k * TAU / 5.0
		Models.place(b, "post/cubbies", Vector3(sin(a), 0, cos(a)) * 1.98, rad_to_deg(a), 0.37)
	Build.collider_cyl(b, 2.55, 3.9, Vector3(0, 1.95, 0))
	Build.light(b, Vector3(0, 4.6, 5.0), Color(1.0, 0.82, 0.55), 1.8, 12.0)
	Build.light(b, Vector3(0, 4.6, -5.0), Color(1.0, 0.82, 0.55), 1.8, 12.0)

func _people() -> void:
	var penny := person("penny", "Penny Farthing", "Stationmaster", at(-74, 5), turn(180.0),
		w._style(Color(0.16, 0.24, 0.36), Color(0.85, 0.65, 0.3), Color(0.14, 0.16, 0.22), {"hat": "cap", "scale": 1.02}), _talk_penny)
	penny.marker_check = func(): return "!" if Game.quest_stage("night_mail") <= 0 and not Game.is_quest_done("night_mail") else ("?" if Game.at_stage("night_mail",
		4) else "")
	var osk := person("oskar", "Oskar", "Has lost his luggage", at(-80, -8), turn(150.0),
		w._style(Color(0.55, 0.45, 0.25), Color(0.35, 0.25, 0.2), Color(0.35, 0.33, 0.3), {"scale": 0.95}), _talk_oskar)
	osk.marker_check = func(): return "!" if not Game.quests.has("left_luggage") else ("?" if Game.at_stage("left_luggage", 1) else "")
	var spots := [Vector2(-52, -60), Vector2(-14, -84), Vector2(56, -76), Vector2(-56, 62), Vector2(4, 90), Vector2(-8, -20), Vector2(92, -4)]
	for i in spots.size():
		var l := Pickup.place(self, at(spots[i].x, spots[i].y, 0.8), "suitcase", 1, "fr_case_%d" % i)
		if l:
			l.add_to_group("suitcase")
			l.collected.connect(func(_q):
				if not Game.quests.has("left_luggage"):
					Game.start_quest("left_luggage")
				Game.add_quest_counter("left_luggage"))
	marker("suitcase", at(spots[0].x, spots[0].y, 1.5))

func _foes() -> void:
	for q in [["boxer", -40, -72], ["paperwing", -32, -78], ["boxer", 34, -80], ["stamper", 50, -78], ["paperwing", 62, -66],
			["boxer", -48, 70], ["paperwing", -36, 80], ["stamper", -14, 88], ["boxer", 10, 84], ["boxer", -16, -4], ["paperwing", 16, 6],
			["stamper", 30, 4], ["boxer", 6, 28]]:
		foe(q[0], at(q[1], q[2]))
	for q in [[-20, -80, "health"], [-54, 58, "health"], [24, 0, "health"], [-40, 2, "thorns"], [90, 14, "health"]]:
		Pickup.place(self, at(q[0], q[1], 0.7), q[2], 25 if q[2] == "health" else 6)

# ------------------------------------------------------------------ the story
func restore() -> void:
	when_near(at(-90, 0), 12.0, _arrive)
	var stage := Game.quest_stage("night_mail")
	var done := Game.is_quest_done("night_mail")
	for i in signals.size():
		if Game.flags.has("signal_%d" % i) or stage >= 2 or done:
			_show_green(i)
	for i in hooks.size():
		if Game.flags.has("mailbag_%d" % i) or stage >= 3 or done:
			hooks[i][1] = true
			(hooks[i][0] as Node3D).visible = false
	if stage >= 2 or done:
		train.start()
	if Game.at_stage("night_mail", 3):
		_send_robbers.call_deferred()

func _arrive() -> void:
	if not Game.flags.has("mail_in"):
		Game.flags["mail_in"] = true
		Game.start_quest("night_mail")
		Game.say("Pip", "A TRAIN! Jax, a train! Can we go on the roof? Say we can go on the roof.")
	if w.checkpoint.distance_to(at(-84, 0)) > 60.0:
		w._set_checkpoint(at(-84, 0, 0.5), deg_to_rad(turn(180.0)))

func _show_green(i: int) -> void:
	signals[i][1] = true
	(signals[i][0] as MeshInstance3D).material_override = Build.glow(Color(0.3, 1.0, 0.45), 3.5)
	(signals[i][4] as OmniLight3D).light_color = Color(0.3, 1.0, 0.5)
	(signals[i][3] as Node3D).rotation.z = 0.8
	(signals[i][5] as Node3D).rotation_degrees.z = -32.0

func _green(i: int) -> void:
	if signals[i][1]:
		return
	Game.flags["signal_%d" % i] = true
	_show_green(i)
	Sfx.play_at("clang", signals[i][2], 2.0, 0.8)
	if not Game.quests.has("night_mail"):
		Game.start_quest("night_mail")
	if Game.at_stage("night_mail", 1):
		Game.add_quest_counter("night_mail")
		if Game.at_stage("night_mail", 2):
			train.start()
			Game.say("Pip", "All green! Listen! It's MOVING! Get on the roof and grab those bags as they come past!")

func _take(i: int) -> void:
	hooks[i][1] = true
	Game.flags["mailbag_%d" % i] = true
	(hooks[i][0] as Node3D).visible = false
	Sfx.play("pick_item", 0.0, 0.9)
	FX.flash((hooks[i][0] as Node3D).global_position, Color(1.0, 0.85, 0.5), 2.4, 0.3)
	if not Game.quests.has("night_mail"):
		Game.start_quest("night_mail")
	if Game.at_stage("night_mail", 2):
		Game.add_quest_counter("night_mail")
		if Game.at_stage("night_mail", 3):
			Game.say("Pip", "That's every bag! And... Jax, there's somebody waiting at Far Sorting. They've got a MASK on.")
			_send_robbers()

func _stopped(which: int) -> void:
	if inside(w.player.global_position.x, w.player.global_position.z) and train.aboard(w.player):
		Game.notify.emit(["Farthing Halt", "Far Sorting"][which], Color(1.0, 0.85, 0.5))

func _send_robbers() -> void:
	if is_instance_valid(robber):
		return
	robber = foe("boxer", at(86, 2), true, "THE HIGHWAYMAN")
	robber.aggro_range = 45.0
	robber.max_hp *= 1.7
	robber.hp = robber.max_hp
	robber.scale = Vector3.ONE * 1.35
	for q in [["paperwing", 90, -8], ["paperwing", 90, 12], ["boxer", 80, 12], ["stamper", 82, -10]]:
		foe(q[0], at(q[1], q[2]))
	robber.defeated.connect(func(_e):
		if Game.at_stage("night_mail", 3):
			Game.advance_quest("night_mail")
			Game.say("Pip", "Under the mask there's another mask. And under that there's a box. He was a parcel all along!"))

func _talk_penny() -> void:
	if not Game.quests.has("night_mail"):
		Game.start_quest("night_mail")
	if Game.at_stage("night_mail", 0):
		say([["Penny Farthing", ["The 11:52 to Far Sorting is running late. By four years.",
			"The signals jammed on red and the rule is, you don't pass a red. So she's stood here. With steam up. Every night. I keep her polished."]],
			["Jax", "Where are the signals?"],
			["Penny Farthing", ["Three, round the line. Follow the track. Hit the lever and stand clear.", "Then there's the mail. In the old days a post-hand rode on the roof and caught the bags off the cranes as she went by. Never stopped. Never spilt a letter. I don't suppose you...? No. It'd be silly to ask."]]], func():
				Game.advance_quest("night_mail")
				for s in signals:
					if s[1] and Game.at_stage("night_mail", 1):
						Game.add_quest_counter("night_mail")
				if Game.at_stage("night_mail", 2):
					train.start())
	elif Game.at_stage("night_mail", 1):
		say([["Penny Farthing", "Two of them are by the bridges. Don't stand on the line when she's running. She's fifty tonnes and she's in a hurry."]])
	elif Game.at_stage("night_mail", 2):
		say([["Penny Farthing", "She's running! She's RUNNING! Up on the roof when she stops, and jump for the bags. She calls here and at Far Sorting, round and round."]])
	elif Game.at_stage("night_mail", 3):
		say([["Penny Farthing", "Robbers at Far Sorting! In MY day we'd have had their hats off! Take the train, it's quicker."]])
	elif Game.at_stage("night_mail", 4):
		say([["Penny Farthing", ["Five bags. Four years late. Every one of them's somebody's birthday.",
			"You've a place on my roof whenever you want one, post-hand. I had this badge made. I had it made four years ago. I hoped."]]],
			func(): Game.advance_quest("night_mail"))
	else:
		say([["Penny Farthing", "The 11:52 left at 11:52. I cried a bit. Don't put that in the log."]])

func _talk_oskar() -> void:
	if not Game.quests.has("left_luggage"):
		say([["Oskar", ["They said, 'Put your cases on the roof rack, sir.' There ISN'T a roof rack. There's just a roof.",
			"Seven cases. All along the line somewhere. One of them's got my sandwiches in it. From four years ago. Don't open that one."]]],
			func(): Game.start_quest("left_luggage"))
	elif Game.at_stage("left_luggage", 1):
		say([["Oskar", ["Seven! All seven! And that's... yes. That's the sandwich one. Hold it further away. Further.",
			"You're a credit to the Post. Take this, and go and wash your hands."]]], func(): Game.advance_quest("left_luggage"))
	elif Game.at_stage("left_luggage", 0):
		say([["Oskar", "They fell off on the bends, mostly. You'll know them. They look tired."]])
	else:
		say([["Oskar", "I'm not going anywhere now. I like it here. I just wanted my slippers."]])

func point_markers() -> void:
	var best := INF
	for s in signals:
		var d: float = (s[2] as Vector3).distance_to(w.player.global_position)
		if not s[1] and d < best:
			best = d
			w.markers["signal"].global_position = s[2] + Vector3.UP * 4.0
	best = INF
	for h in hooks:
		var d: float = (h[0] as Node3D).global_position.distance_to(w.player.global_position)
		if not h[1] and d < best:
			best = d
			w.markers["mailbag"].global_position = (h[0] as Node3D).global_position + Vector3.UP * 1.0
	if Game.at_stage("night_mail", 2) and not train.aboard(w.player):
		w.markers["mailbag"].global_position = w.markers["train"].global_position
	_nearest("suitcase")
	if is_instance_valid(robber):
		w.markers["highwayman"] = robber

func places() -> Array:
	return [["Farthing Halt", p.world_at(-72, 0)], ["Far Sorting", p.world_at(84, 4)], ["The Dead Letter Ring", p.world_at(6, 14)],
		["North bridge", p.world_at(18, -74)], ["South bridge", p.world_at(34, 66)], ["Way back", p.world_at(-112, 0)]]
