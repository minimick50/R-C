class_name LogRun
extends Pastime
## The log run at Mossgate. Timber comes down the river all day; hop from one log to the next and see how far he can get without
## wet feet. They sink under him, the small ones soonest, and one in a few is not a log.

const FROM := -33.0
const TO := 86.0
const PIER := -24.0
const LANES := [-3.1, 0.1, 3.3]
const PACE := 4.0
const GAP := 7.6
const HOLD := [3.6, 2.1, 1.0]
const LONG := [5.2, 3.4, 4.6]
const FAT := [0.6, 0.46, 0.55]

var logs: Array = []             # {"body", "x", "lane", "kind", "sunk", "held", "roll", "skin", "eyes"}
var far := 0.0
var _on := {}
var _started := false
var _water := Terrain.WATER_LEVEL
var _t := 0.0

## The banks along the run, which the world's own rocks leave alone.
static func beside(p: Vector3) -> bool:
	return p.x > FROM - 6.0 and p.x < TO + 6.0 and absf(p.z - Terrain.river_z(p.x)) < 10.5

static func add_to(scene: Node3D) -> void:
	var l := LogRun.new()
	l.name = "LogRun"
	l.w = scene
	scene.add_child(l)

func _spot(x: float, lane: float) -> Vector3:
	return Vector3(x, _water, Terrain.river_z(x) + lane)

func _ready() -> void:
	_pier(PIER, true)
	_pier(TO - 1.0, false)
	var rng := RandomNumberGenerator.new()
	rng.seed = 33
	var i := 0
	for lane in 3:
		var x := FROM + lane * GAP / 3.0
		while x < TO:
			var roll := rng.randf()
			var kind := 0 if roll < 0.5 else (1 if roll < 0.82 else 2)
			if i > 0 and logs[-1]["kind"] == 2 and kind == 2:
				kind = 0
			_log(x, lane, kind, rng)
			x += GAP
			i += 1

func _log(x: float, lane: int, kind: int, rng: RandomNumberGenerator) -> void:
	var b := AnimatableBody3D.new()
	b.sync_to_physics = false
	add_child(b)
	var long: float = LONG[kind]
	var r: float = FAT[kind]
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(long, r * 1.5, r * 1.9)
	cs.shape = box
	b.add_child(cs)
	var skin := Build.pivot(b)
	var bark := Build.mat(Color(0.42, 0.3, 0.2).lerp(Color(0.5, 0.38, 0.28), rng.randf()), 0.95, 0.0, 0.0, "bark")
	var moss := Build.mat(Color(0.34, 0.5, 0.2), 0.95, 0.0, 0.0, "leaf")
	var eyes: Node3D = null
	Build.cyl(skin, r, long, bark, Vector3.ZERO, Vector3(0, 0, 90), r * 0.93, 14)
	if kind == 2:
		# It would very much like to be taken for a log
		for k in 5:
			Build.cyl(b, 0.17, 0.3, moss, Vector3(-long * 0.36 + k * long * 0.17, r * 0.86, 0), Vector3.ZERO, 0.02, 6)
		eyes = Build.pivot(b, Vector3(long * 0.4, r * 0.8, 0))
		for s in [-1, 1]:
			Build.sphere(eyes, 0.17, Build.mat(Color(0.98, 0.9, 0.5), 0.2), Vector3(0, 0.05, s * 0.28), Vector3.ONE, 14)
			Build.sphere(eyes, 0.09, Build.mat(Color(0.06, 0.08, 0.05), 0.1), Vector3(0.11, 0.08, s * 0.28), Vector3(0.6, 1.2, 0.6), 10)
			Build.sphere(eyes, 0.2, bark, Vector3(-0.04, -0.03, s * 0.28), Vector3.ONE, 12)
		eyes.scale = Vector3(1, 0.05, 1)
	else:
		for s in [-1, 1]:
			Build.cyl(skin, r * 0.88, 0.05, Build.mat(Color(0.86, 0.7, 0.46), 0.85, 0.0, 0.0, "planks"),
				Vector3(s * (long * 0.5 + 0.01), 0, 0), Vector3(0, 0, 90), -1.0, 14)
			Build.torus(skin, r * 0.34, r * 0.42, Build.mat(Color(0.62, 0.45, 0.28), 0.9), Vector3(s * (long * 0.5 + 0.03), 0, 0), Vector3(0, 0, 90))
		Build.cyl(skin, 0.09, 0.5, bark, Vector3(rng.randf_range(-0.3, 0.3) * long, 0, r + 0.1), Vector3(70, 0, 0), 0.05, 8)
		if rng.randf() < 0.6:
			Build.sphere(skin, r * 0.9, moss, Vector3(rng.randf_range(-0.25, 0.25) * long, -r * 0.35, 0), Vector3(1.5, 0.85, 0.95), 12)
	logs.append({"body": b, "x": x, "lane": lane, "kind": kind, "sunk": 0.0, "held": 0.0, "roll": rng.randf() * TAU, "skin": skin, "eyes": eyes})

## A jetty at the foot of the bank, with stairs along the water from the grass above.
func _pier(x: float, first: bool) -> void:
	var away := -1.0 if first else 1.0
	var along := Terrain.river_z(x + away * 4.0) - Terrain.river_z(x)
	var body := StaticBody3D.new()
	add_child(body)
	body.position = Vector3(x, 0, Terrain.river_z(x))
	body.rotation.y = -atan2(along * away, 4.0)
	var up := func(lx: float, d: float) -> float:
		var q: Vector3 = body.global_transform * Vector3(lx, 0, -d)
		return Terrain.height_at(q.x, q.z)
	var y := -0.15
	var top := y + 2.0
	for k in 5:
		top = maxf(top, float(up.call(away * (6.0 + k), 9.6)) + 0.08)
	var run := (top - y) * 1.45
	var wood := Build.mat(Color(0.58, 0.44, 0.31), 0.85, 0.0, 0.0, "planks")
	var dark := Structures.m_wood_dark()
	# The jetty
	Build.collider_box(body, Vector3(3.4, 0.24, 2.4), Vector3(0, y - 0.12, -5.5))
	for k in 8:
		Build.box(body, Vector3(0.41, 0.1, 2.4 + 0.1 * (k % 3)), wood, Vector3(-1.5 + k * 0.43, y - 0.05, -5.5 + 0.03 * (k % 2)),
			Vector3(0, (k % 3 - 1) * 0.9, 0))
	for sx in [-1.6, 1.6]:
		for d in [4.4, 6.6]:
			Build.cyl(body, 0.12, 3.8, dark, Vector3(sx, y - 1.4, -d), Vector3.ZERO, 0.1, 10)
	# The stairs
	var tilt := atan2(top - y, run)
	var long := Vector2(run, top - y).length()
	var mid := Vector3(away * (1.7 + run * 0.5), (y + top) * 0.5, -5.6)
	Build.collider_box(body, Vector3(long + 0.3, 0.2, 1.7), mid + Vector3(away * sin(tilt), -cos(tilt), 0) * 0.1, Vector3(0, 0, rad_to_deg(tilt) * away))
	var n := int((top - y) / 0.3)
	for k in n:
		var u := (k + 0.5) / n
		Build.box(body, Vector3(run / n + 0.1, 0.1, 1.7), wood, Vector3(away * (1.7 + run * u), y + (top - y) * u + 0.04, -5.6))
	for d in [4.72, 6.48]:
		Build.box(body, Vector3(long, 0.26, 0.09), dark, Vector3(mid.x, mid.y - 0.12, -d), Vector3(0, 0, rad_to_deg(tilt) * away))
	Build.box(body, Vector3(long, 0.08, 0.1), dark, Vector3(mid.x, mid.y + 1.05, -4.72), Vector3(0, 0, rad_to_deg(tilt) * away))
	for k in 5:
		var u := k / 4.0
		Build.cyl(body, 0.07, 1.2 + (top - y) * u + 2.4, dark, Vector3(away * (1.7 + run * u),
			(y + 1.1 + (top - y) * u) - (1.2 + (top - y) * u + 2.4) * 0.5, -4.72), Vector3.ZERO, -1.0, 8)
	# The landing at the top
	var lx := away * (1.7 + run + 1.4)
	Build.collider_box(body, Vector3(2.7, 0.24, 5.6), Vector3(lx, top - 0.12, -7.4))
	for k in 13:
		Build.box(body, Vector3(3.0 + 0.1 * (k % 2), 0.1, 0.41), wood, Vector3(lx, top - 0.05, -4.8 - k * 0.43), Vector3(0, (k % 3 - 1) * 0.8, 0))
	for sx in [-1.4, 1.4]:
		Build.cyl(body, 0.12, top + 5.0, dark, Vector3(lx + sx, top - (top + 5.0) * 0.5 + 1.1, -4.75), Vector3.ZERO, 0.1, 10)
	Build.box(body, Vector3(2.8, 0.08, 0.1), dark, Vector3(lx, top + 1.0, -4.75))
	Models.place(body, "props/lamp_pole", Vector3(-away * 1.3, y, -6.2), 0.0, 0.8)
	Build.light(body, Vector3(-away * 1.0, y + 2.6, -5.8), Color(1.0, 0.82, 0.55), 1.4, 7.0)
	var gate: Vector3 = body.global_transform * Vector3(lx, 0, -11.0)
	StarFloor.keep_clear(self, Vector2(gate.x, gate.z), 4.5)
	if first:
		var post := Build.pivot(body, Vector3(lx - 2.9, float(up.call(lx - 2.9, 10.6)), -10.6), Vector3(0, 180, 0))
		for sx in [-1.3, 1.3]:
			Build.cyl(post, 0.07, 2.3, dark, Vector3(sx, 1.1, 0), Vector3.ZERO, -1.0, 8)
		Cottage.board(post, "THE LOG RUN", Vector3(0, 1.95, 0), Color(0.2, 0.34, 0.24), "planks", Color(1.0, 0.92, 0.72), 4.0)
		var stand: Vector3 = body.global_transform * Vector3(lx + 2.5, 0, -10.4)
		stand.y = Terrain.height_at(stand.x, stand.z)
		NPC.create(self, "otis", "Otis", "Sends the timber down", stand, 200.0,
			{"skin": Color(0.5, 0.35, 0.26), "hair": Color(0.24, 0.16, 0.12), "hair_style": "short", "hat": "ranger", "outfit": "vest",
			"top": Color(0.72, 0.26, 0.2), "top2": Color(0.24, 0.3, 0.24), "accent": Color(0.24, 0.3, 0.24),
			"pants": Color(0.34, 0.3, 0.26), "build": "stout", "tash": true}, _talk)
	else:
		# The bell at the far end
		var frame := Build.pivot(body, Vector3(-1.3, y, -4.6))
		Build.cyl(frame, 0.08, 2.4, dark, Vector3(0, 1.2, 0), Vector3.ZERO, -1.0, 8)
		Build.box(frame, Vector3(0.1, 0.1, 0.8), dark, Vector3(0, 2.35, 0.3))
		var bell := Build.pivot(frame, Vector3(0, 2.25, 0.55))
		Build.cyl(bell, 0.2, 0.3, Build.mat(Color(0.92, 0.7, 0.32), 0.3, 0.85), Vector3(0, -0.2, 0), Vector3.ZERO, 0.1, 16)
		Swaying.on(bell, 0.12, 1.6)

func _talk() -> void:
	if busy:
		return
	var b := int(best("logs"))
	var lines := [["Otis", ["River's running nicely. Feet dry? Good. For now.",
		"I send them down, the mill picks them up. What happens in between is your own affair.",
		"Remember, if it blinks, don't stand on it."][randi() % 3]]]
	if b == 0:
		lines = [["Otis",
			"See that timber? I used to ride it down to the lower jetty every morning. A hundred and ten metres, and never a wet sock."],
			["Otis", "They go under if you stand about. Big ones give you a few seconds. Little ones, not so many."],
			["Otis", "And some of them aren't logs. You'll know. They blink."]]
	elif not won("logs"):
		lines.append(["Otis", "%d metres, your best. The bell's at a hundred and ten." % b])
	lines.append(w._choice([["Watch me.", start], ["I like my socks dry.", func(): pass]]))
	w._talk(lines)

func start() -> void:
	busy = true
	_on = {}
	far = 0.0
	_started = false
	_t = 0.0
	hud("Hop from log to log. Don't stand about!")
	say("Down the stairs, and off the jetty on to a log!", UI.GOLD, 0.0)

func stop(why := "") -> void:
	busy = false
	hud_off()
	if why != "":
		Game.notify.emit(why, UI.CREAM)

func _physics_process(delta: float) -> void:
	var p := him().global_position
	if p.x < FROM - 90.0 or p.x > TO + 90.0 or absf(p.z - 55.0) > 95.0:
		return
	_t += delta
	var under := {}
	for l in logs:
		l["x"] += PACE * delta
		if l["x"] > TO + 4.0:
			l["x"] -= TO + 4.0 - (FROM - 4.0)
			l["sunk"] = 0.0
			l["held"] = 0.0
		var b: AnimatableBody3D = l["body"]
		var x: float = l["x"]
		var kind: int = l["kind"]
		var at := _spot(x, LANES[l["lane"]])
		var ahead := _spot(x + 0.6, LANES[l["lane"]])
		# In and out of the reeds at either end
		var edge := clampf(minf(x - (FROM - 4.0), TO + 4.0 - x) / 4.0, 0.0, 1.0)
		var on := him().is_on_floor() and _under(b, p, kind)
		if on:
			under = l
			l["held"] += delta
			if l["held"] > HOLD[kind]:
				l["sunk"] = minf(l["sunk"] + 1.5 * delta, 2.0)
		else:
			l["held"] = maxf(l["held"] - delta * 0.8, 0.0)
			if l["held"] < HOLD[kind]:
				l["sunk"] = maxf(l["sunk"] - 1.0 * delta, 0.0)
		var heavy := 0.12 * clampf(l["held"] / HOLD[kind], 0.0, 1.0)
		b.global_position = at + Vector3(0, 0.12 + sin(_t * 1.5 + x * 0.4) * 0.04 - heavy - float(l["sunk"]) - (1.0 - edge) * 1.4, 0)
		b.rotation.y = -atan2(ahead.z - at.z, 0.6)
		l["roll"] += delta * (1.6 if on else 0.25)
		(l["skin"] as Node3D).rotation.x = l["roll"] if kind != 2 else 0.0
		if l["eyes"]:
			var e: Node3D = l["eyes"]
			e.scale.y = move_toward(e.scale.y, 1.0 if on or p.distance_to(b.global_position) < 5.0 and fmod(_t + x, 3.0) > 2.6 else 0.05, delta * 9.0)
			if on and l["held"] > 0.1 and l["held"] - delta <= 0.1:
				Sfx.play_at("hurt", b.global_position, -4.0, 0.5)
				if busy:
					say("That's not a log!", UI.ORANGE, 0.9)
	# The river goes on under him while he is in the air, so a hop is as long as it looks from the log
	if under.is_empty() and not _on.is_empty():
		if him().is_on_floor() or p.y < _water:
			if not busy:
				_on = {}
		else:
			him().global_position.x += PACE * delta
	elif not busy:
		_on = under
	if not busy:
		return
	_fade_words(delta)
	if him().dead or Vector2(p.x, p.z).distance_to(Vector2(clampf(p.x, FROM, TO), Terrain.river_z(clampf(p.x, FROM, TO)))) > 24.0:
		stop()
		return
	if not under.is_empty():
		if not _started:
			_started = true
			say("")
			Game.notify.emit("Go!", UI.GREEN)
		if not _on.is_empty() and under != _on:
			Sfx.play_at("ui", p, -6.0, 0.9)
		_on = under
	if _started:
		far = maxf(far, p.x - PIER)
		clock("%d m" % int(far), UI.GOLD if far > best("logs") and best("logs") > 0.0 else UI.CREAM)
		if p.x >= TO - 4.0:
			_finish(true)
		elif p.y < _water + 0.02 and under.is_empty():
			_finish(false)
		elif under.is_empty() and him().is_on_floor():
			_finish(false, true)
	elif p.y < _water - 0.3:
		stop("In already? Back on the jetty, then.")

func _under(b: Node3D, p: Vector3, kind: int) -> bool:
	var q := b.to_local(p)
	return absf(q.x) < LONG[kind] * 0.5 + 0.25 and absf(q.z) < FAT[kind] + 0.35 and q.y > -0.1 and q.y < 1.1

func _finish(all: bool, ashore := false) -> void:
	if all:
		far = TO - PIER
	var record := keep("logs", floorf(far))
	var pay := int(far / 4.0)
	var first := false
	if all:
		first = prize("logs", 320, 60 + pay)
		pay = 320 if first else 60 + pay
		Sfx.play_at("crystal", him().global_position, 4.0, 0.7)
	else:
		Game.add_credits(pay)
	if not all and not ashore:
		FX.ring(him().global_position * Vector3(1, 0, 1) + Vector3(0, _water + 0.05, 0), Color(0.8, 0.95, 1.0), 2.6, 0.5)
		FX.sparks(him().global_position + Vector3.UP * 0.3, Color(0.85, 0.96, 1.0), 18, 5.0)
	stop("%s  +%d credits" % ["All the way down, and dry!" if all else ("Back on dry land.  %d metres.%s" if ashore else "Splash!  %d metres.%s") % [int(far),
		"  Your best yet!" if record and far > 5.0 else ""], pay])
	if first:
		Game.say("Pip", "A hundred and ten metres and not one wet sock! Mine don't count. I haven't got feet. Well. I have. They don't get socks.")
