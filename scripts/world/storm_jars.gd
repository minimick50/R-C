class_name StormJars
extends Pastime
## Bottled lightning, on the flats of Vesper. A ring on the ground shows where the next bolt will fall. Run in, set a jar down,
## and be gone before it lands. Tilda Ampere buys them by the dozen.

const SPOT := Vector2(12, 80)
const R := 14.0
const LIMIT := 60.0
const WANT := 10
const WARN := 2.7
const REACH := 2.3

var left := 0.0
var got := 0
var marks: Array = []            # {"at", "t", "disc", "ring", "jar"}
var _next := 0.0
var _rack: Array[Node3D] = []
var _glass: Array[MeshInstance3D] = []
var _tower: OmniLight3D
var _coil: MeshInstance3D
var _c := Vector3.ZERO
var _stun := 0.0

static func add_to(scene: Node3D) -> void:
	var s := StormJars.new()
	s.name = "StormJars"
	s.w = scene
	scene.add_child(s)

func _ready() -> void:
	_c = Vector3(SPOT.x, Stormfront.height_at(SPOT.x, SPOT.y), SPOT.y)
	StarFloor.arena(self, _c + Vector3.UP * 0.06, R + 1.0, Build.mat(Color(0.42, 0.42, 0.48), 0.8, 0.0, 0.0, "stone"), Build.mat(Color(0.1, 0.12, 0.18), 0.5, 0.1, 0.0, "stone"), Build.mat(Color(0.8, 0.52, 0.32), 0.35, 0.7), Color(0.6, 0.9, 1.0), {"motif": "bolts", "inner": 1.4, "bands": 2.7, "salt": 17})
	var copper := Build.mat(Color(0.86, 0.5, 0.3), 0.3, 0.8)
	var dark := Build.mat(Color(0.2, 0.21, 0.25), 0.6, 0.4)
	# Rods round the edge, wired to one another
	var last := Vector3.ZERO
	for k in 9:
		var a := k * TAU / 8.0 + 0.2
		var p := _c + Vector3(sin(a), 0, cos(a)) * (R + 2.2)
		p.y = Stormfront.height_at(p.x, p.z)
		var top := p + Vector3.UP * 6.4
		if k < 8:
			var b := StaticBody3D.new()
			add_child(b)
			b.position = p
			Build.collider_cyl(b, 0.35, 5.0, Vector3(0, 2.5, 0))
			Build.cyl(b, 0.5, 0.5, dark, Vector3(0, 0.15, 0), Vector3.ZERO, 0.36, 12)
			Build.cyl(b, 0.11, 6.4, copper, Vector3(0, 3.2, 0), Vector3.ZERO, 0.05, 10)
			for j in 4:
				Build.torus(b, 0.12, 0.3 - j * 0.035, Build.mat(Color(0.75, 0.82, 0.86), 0.25, 0.1), Vector3(0, 4.3 + j * 0.34, 0))
			Build.sphere(b, 0.24, copper, Vector3(0, 6.5, 0), Vector3.ONE, 16)
		if k > 0:
			for j in 6:
				var u := last.lerp(top, j / 6.0) - Vector3.UP * sin(j / 6.0 * PI) * 1.1
				var v := last.lerp(top, (j + 1) / 6.0) - Vector3.UP * sin((j + 1) / 6.0 * PI) * 1.1
				var d := v - u
				Build.cyl(self, 0.025, d.length() + 0.02, dark, (u + v) * 0.5, Vector3.ZERO, -1.0, 5).basis = Basis(Quaternion(Vector3.UP, d.normalized()))
		last = top
	_hut(copper, dark)
	_show_jars(WANT if won("jars") else 0)

func _hut(copper: Material, dark: Material) -> void:
	var out := Vector3(-0.6, 0, 0.8)
	var at := _c + out * (R + 6.6)
	at.y = Stormfront.height_at(at.x, at.z)
	var yaw := rad_to_deg(atan2(-out.x, -out.z))
	var hut := StaticBody3D.new()
	hut.add_to_group("house")
	add_child(hut)
	hut.position = at
	hut.rotation_degrees.y = yaw
	var size := Vector3(6.0, 3.0, 4.2)
	Build.box(hut, Vector3(6.6, 0.4, 5.0), Build.mat(Color(0.36, 0.36, 0.4), 0.9, 0.0, 0.0, "stone"), Vector3(0, 0.0, 0))
	Build.box(hut, size, Build.mat(Color(0.5, 0.54, 0.6), 0.5, 0.35, 0.0, "plates"), Vector3(0, 0.2 + size.y * 0.5, 0))
	Build.collider_box(hut, Vector3(size.x, 3.6, size.z), Vector3(0, 1.8, 0))
	Cottage.module(hut, size, 0.2, Color(0.86, 0.5, 0.3), Color(0.7, 0.92, 1.0))
	Cottage.board(hut, "AMPERE & DAUGHTER", Vector3(0, 3.05, size.z * 0.5 + 0.2), Color(0.12, 0.16, 0.24), "metal", Color(0.7, 0.92, 1.0), 6.4)
	Build.cyl(hut, 0.5, 2.4, dark, Vector3(1.6, 4.4, -0.6), Vector3.ZERO, 0.34, 16)
	for k in 7:
		Build.torus(hut, 0.4, 0.62, copper, Vector3(1.6, 3.7 + k * 0.26, -0.6))
	_coil = Build.sphere(hut, 0.62, Build.glow(Color(0.55, 0.85, 1.0), 0.6).duplicate(), Vector3(1.6, 6.0, -0.6), Vector3(1, 0.7, 1), 20)
	_tower = Build.light(hut, Vector3(1.6, 6.3, -0.6), Color(0.6, 0.88, 1.0), 0.6, 26.0)
	# The rack
	var rack := StaticBody3D.new()
	add_child(rack)
	var side := out.cross(Vector3.UP)
	rack.position = _c + out * (R + 3.6) + side * 5.0
	rack.position.y = Stormfront.height_at(rack.position.x, rack.position.z)
	rack.rotation_degrees.y = yaw
	Build.collider_box(rack, Vector3(3.6, 2.0, 0.7), Vector3(0, 1.0, 0))
	var wood := Build.mat(Color(0.42, 0.32, 0.26), 0.85, 0.0, 0.0, "planks_dark")
	for y in [0.45, 1.35]:
		Build.box(rack, Vector3(3.5, 0.1, 0.62), wood, Vector3(0, y, 0))
	for x in [-1.75, 1.75]:
		Build.box(rack, Vector3(0.12, 2.3, 0.6), wood, Vector3(x, 1.05, 0))
	for k in WANT:
		var j := _jar(rack)
		j.position = Vector3(-1.36 + (k % 5) * 0.68, 0.5 + 0.9 * (k / 5), 0)
		_rack.append(j)
	NPC.create(self, "tilda", "Tilda Ampere", "Storms, retail and wholesale", rack.position + side * -2.9 - out * 0.3, yaw, {"skin": Color(0.36, 0.25, 0.2), "hair": Color(0.92, 0.92, 0.96), "hair_style": "bun", "hat": "goggles", "outfit": "coat", "top": Color(0.3, 0.36, 0.5), "top2": Color(0.86, 0.5, 0.3), "accent": Color(0.86, 0.5, 0.3), "pants": Color(0.22, 0.24, 0.3)}, _talk)

func _jar(parent: Node3D) -> Node3D:
	var n := Build.pivot(parent)
	Build.cyl(n, 0.24, 0.5, Build.mat(Color(0.75, 0.92, 1.0, 0.3), 0.05, 0.1), Vector3(0, 0.27, 0), Vector3.ZERO, 0.22, 18).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Build.cyl(n, 0.2, 0.1, Build.mat(Color(0.86, 0.5, 0.3), 0.3, 0.8), Vector3(0, 0.57, 0), Vector3.ZERO, -1.0, 16)
	Build.torus(n, 0.19, 0.26, Build.mat(Color(0.86, 0.5, 0.3), 0.3, 0.8), Vector3(0, 0.03, 0))
	var bolt := Build.pivot(n, Vector3(0, 0.26, 0))
	bolt.name = "Bolt"
	for g in [[0.05, 0.1, 30.0], [-0.03, -0.02, -34.0], [0.04, -0.13, 28.0]]:
		Build.box(bolt, Vector3(0.04, 0.17, 0.04), Build.glow(Color(0.85, 0.96, 1.0), 4.5), Vector3(g[0], g[1], 0), Vector3(0, 0, g[2])).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bolt.visible = false
	return n

func _show_jars(n: int) -> void:
	for k in _rack.size():
		(_rack[k].get_node("Bolt") as Node3D).visible = k < n
	var full := float(n) / WANT
	(_coil.material_override as ShaderMaterial).set_shader_parameter("energy", 0.5 + full * 3.2)
	_tower.light_energy = 0.6 + full * 3.4

func _talk() -> void:
	if busy:
		return
	var b := int(best("jars"))
	var lines := [["Tilda Ampere", ["Back again? Good. The lamps are getting dim.", "They're brightest when it's really foul out. Lovely evening for it.", "Same as before. In, down, OUT."][randi() % 3]]]
	if b == 0:
		lines = [["Tilda Ampere", "Lightning! Falls out of the sky, free of charge, and everybody RUNS from it. No head for business."], ["Tilda Ampere", "You see a ring on the ground, you put a jar in it. Then you go somewhere else, quickly. Somewhere else is the important part."], ["Tilda Ampere", "Ten jars in a minute and I'll pay you properly."]]
	elif b >= WANT and not won("jars"):
		lines = [["Tilda Ampere", "Ready?"]]
	lines.append(w._choice([["Give me the jars.", start], ["Not in this weather.", func(): pass]]))
	w._talk(lines)

func start() -> void:
	if foes_near(_c, R + 6.0):
		Game.notify.emit("Not with company about. Clear them off first.", UI.ORANGE)
		return
	busy = true
	left = LIMIT
	got = 0
	_next = 1.4
	_stun = 0.0
	_show_jars(0)
	hud("%s  set a jar down inside the ring, then get clear" % UI.key("interact"))
	say("Watch the ground!", UI.GOLD, 1.8)

func stop(why := "") -> void:
	busy = false
	hud_off()
	for m in marks:
		for k in ["disc", "ring", "jar"]:
			if m[k]:
				(m[k] as Node).queue_free()
	marks.clear()
	_show_jars(WANT if won("jars") else mini(got, WANT))
	if why != "":
		Game.notify.emit(why, UI.CREAM)

func _process(delta: float) -> void:
	if not busy or get_tree().paused:
		return
	var p := him().global_position
	if him().dead or Vector2(p.x - _c.x, p.z - _c.z).length() > R + 14.0:
		stop("Tilda has taken her jars back.")
		return
	_fade_words(delta)
	left -= delta
	clock("%d     %d / %d" % [int(ceil(maxf(left, 0.0))), got, WANT], UI.RED if left < 10.0 else (UI.GOLD if got >= WANT else UI.CREAM))
	if left <= 0.0:
		_finish()
		return
	if _stun > 0.0:
		_stun -= delta
		hold_still()
	_next -= delta
	if _next <= 0.0 and left > WARN:
		_mark()
		_next = lerpf(2.5, 1.35, 1.0 - left / LIMIT)
	var here := {}
	for m in marks:
		if m["jar"] == null and Vector2(p.x - m["at"].x, p.z - m["at"].z).length() < REACH and (here.is_empty() or m["t"] > here["t"]):
			here = m
	if not here.is_empty() and Input.is_action_just_pressed("interact") and _stun <= 0.0:
		var j := _jar(self)
		j.global_position = here["at"]
		here["jar"] = j
		Sfx.play_at("ui", here["at"], 0.0, 1.4)
		say("Now RUN!", UI.ORANGE, 0.9)
	for m in marks.duplicate():
		m["t"] += delta
		var u: float = m["t"] / WARN
		(m["disc"] as Node3D).scale = Vector3(maxf(u, 0.03), 1, maxf(u, 0.03))
		if u >= 1.0:
			marks.erase(m)
			_strike(m)

func _mark() -> void:
	var p := him().global_position
	var at := _c
	for k in 30:
		var a := randf() * TAU
		var r := sqrt(randf()) * (R - 2.4)
		at = _c + Vector3(sin(a) * r, 0.16, cos(a) * r)
		var d := Vector2(p.x - at.x, p.z - at.z).length()
		if r > 2.6 and d > 3.6 and d < 15.0 and marks.all(func(m): return m["at"].distance_to(at) > 5.0):
			break
	var ring := Build.torus(self, REACH - 0.16, REACH, Build.glow(Color(0.65, 0.9, 1.0), 3.2), at)
	ring.scale.y = 0.2
	var disc := Build.cyl(self, REACH, 0.03, Build.glow(Color(0.55, 0.85, 1.0, 0.4), 2.0), at, Vector3.ZERO, -1.0, 32)
	for m in [ring, disc]:
		(m as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	marks.append({"at": at, "t": 0.0, "disc": disc, "ring": ring, "jar": null})
	Sfx.play_at("ui", at, -4.0, 0.8)

func _strike(m: Dictionary) -> void:
	var at: Vector3 = m["at"]
	(m["ring"] as Node).queue_free()
	(m["disc"] as Node).queue_free()
	for k in 3:
		var lean := Vector3(randf_range(-6, 6), 0, randf_range(-6, 6))
		var bolt := Build.box(self, Vector3(0.3 - k * 0.09, 46.0, 0.3 - k * 0.09), Build.glow(Color(0.85, 0.94, 1.0), 8.0), at + Vector3.UP * 23.0 + Vector3(randf_range(-0.4, 0.4), 0, randf_range(-0.4, 0.4)) * k, lean)
		bolt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var t := bolt.create_tween()
		t.tween_property(bolt, "scale", Vector3(0.05, 1, 0.05), 0.22 + k * 0.06)
		t.tween_callback(bolt.queue_free)
	FX.flash(at + Vector3.UP, Color(0.75, 0.9, 1.0), 6.0, 0.22)
	FX.ring(at + Vector3.UP * 0.1, Color(0.7, 0.9, 1.0), REACH * 1.7, 0.35)
	FX.shake_near(at, 0.22)
	Sfx.play_at("explode", at, -7.0, 1.7)
	var p := him().global_position
	var gap := Vector2(p.x - at.x, p.z - at.z)
	if gap.length() < REACH:
		_stun = 0.9
		him().velocity = Vector3(gap.x, 0, gap.y).normalized() * 6.0 + Vector3.UP * 7.0
		him().model.hurt()
		say("ZAP!  Get clear sooner", UI.RED, 1.3)
		Sfx.play_at("hurt", p, 0.0, 1.2)
	if m["jar"]:
		var j: Node3D = m["jar"]
		(j.get_node("Bolt") as Node3D).visible = true
		got += 1
		if _stun <= 0.0:
			say("Got one!" if got != WANT else "That's ten! Keep going!", UI.GREEN, 0.9)
		Sfx.play_at("crystal", at, 2.0, 0.8 + 0.05 * got)
		var to := _rack[mini(got, WANT) - 1].global_position
		var t := j.create_tween()
		t.tween_property(j, "global_position", (at + to) * 0.5 + Vector3.UP * 6.0, 0.35).set_ease(Tween.EASE_OUT)
		t.tween_property(j, "global_position", to, 0.35).set_ease(Tween.EASE_IN)
		t.tween_callback(func():
			j.queue_free()
			_show_jars(mini(got, WANT)))

func _finish() -> void:
	var record := keep("jars", got)
	var pay := got * 8
	var first := false
	if got >= WANT:
		first = prize("jars", 360, 60 + pay)
		pay = 360 if first else 60 + pay
	else:
		Game.add_credits(pay)
	stop("%d jars of lightning.%s  +%d credits" % [got, "  Your best yet!" if record and got > 1 else "", pay])
	if first:
		w._talk([["Tilda Ampere", "TEN! In a minute! Look at them. LOOK at them. That's the whole of Stormwatch lit till spring, that is."], ["Pip", "One of them's looking at me, Jax. Lightning shouldn't LOOK at people."]])
