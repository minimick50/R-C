class_name CinderOrgan
extends Node3D
## The Cinder Organ on Embrys: a stair of basalt columns wound round a crown of tall hollow ones, like the pipes of an organ.
## Every step sounds a note. Two of them are geysers, which throw Jax up to the next; four near the top sink under him. There is
## a brazier at the top, and when it is lit the whole thing plays.

const SPOT := Vector2(120, 120)
const STEPS := 24
const GEYSERS := [7, 15]
const SINKERS := [18, 19, 21, 22]
const RISE := 0.86
const THROW := 3.3
const CAP := 1.18
const SCALE := [0, 3, 5, 7, 10, 12]      # semitones: a minor scale with nothing in it that can sound wrong
const TUNE := [0, 4, 7, 9, 7, 4, 2, 5, 9, 12, 9, 7, 11, 14, 17, 19, 17, 14, 12, 16, 19, 23]

var w: Node3D
var steps: Array = []            # {"body", "cap", "top" (y of its top, at rest), "at", "glow", "sunk"}
var top_y := 0.0
var _player: Player
var _on := -1
var _t := 0.0
var _springs := {}               # step -> [Bouncer, plume, light]
var _pipes: Array[MeshInstance3D] = []
var _flames: Array[Node3D] = []
var _tune := -1
var _beat := 0.0
var _lamp: OmniLight3D

static func add_to(scene: Node3D) -> void:
	var o := CinderOrgan.new()
	o.name = "CinderOrgan"
	o.w = scene
	scene.add_child(o)

static func pitch(n: int) -> float:
	return 0.5 * pow(2.0, (SCALE[n % SCALE.size()] + 12 * (n / SCALE.size())) / 12.0)

func _ready() -> void:
	var c := Ashlands.point(SPOT.x, SPOT.y)
	position = c
	StarFloor.keep_clear(self, SPOT, 13.5)
	_build_stair()
	_build_crown()
	_build_skirt()
	if Game.flags.has("organ_lit"):
		_show_lit()

func _hue(k: int) -> Color:
	return Color.from_hsv(lerpf(0.02, 0.12, float(k) / STEPS), 0.75, 1.0)

func _column(at: Vector3, high: float, r: float, turn: float, solid := true) -> StaticBody3D:
	var b := StaticBody3D.new()
	add_child(b)
	b.position = at
	b.rotation.y = turn
	var stone := Ashlands.m_basalt() if int(absf(at.x * 7.0 + at.z * 3.0)) % 2 else Ashlands.m_basalt_light()
	Build.cyl(b, r, high + 1.0, stone, Vector3(0, high * 0.5 - 0.5, 0), Vector3.ZERO, r * 0.97, 6)
	# Basalt breaks across as it cools: a groove every so often
	var y := fmod(absf(at.x * 1.7 + at.z), 1.6) + 1.0
	while y < high - 0.6:
		Build.cyl(b, r + 0.035, 0.07, Ashlands.m_dark(), Vector3(0, y, 0), Vector3.ZERO, -1.0, 6).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		y += 1.5 + fmod(absf(at.z * 2.3 + y), 1.3)
	if solid:
		Build.collider_cyl(b, r * 0.95, high + 1.0, Vector3(0, high * 0.5 - 0.5, 0))
	return b

func _build_stair() -> void:
	var a := 2.4
	var y := 0.95
	for i in STEPS:
		var r := lerpf(10.6, 6.3, float(i) / (STEPS - 1))
		var at := Vector3(sin(a) * r, 0, cos(a) * r)
		a += (3.5 if i < 16 else 3.2) / r
		if i > 0:
			y += RISE if not GEYSERS.has(i - 1) else THROW
		if GEYSERS.has(i):
			y -= RISE * 0.6
		var b := _column(at, y, CAP, i * 0.7)
		var glow := Build.glow(_hue(i), 0.25).duplicate() as ShaderMaterial
		var cap := Build.cyl(b, CAP * 0.72, 0.05, glow, Vector3(0, y + 0.012, 0), Vector3.ZERO, -1.0, 6)
		cap.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		steps.append({"body": b, "cap": cap, "top": y, "at": at, "glow": glow, "sunk": 0.0})
		if GEYSERS.has(i):
			_geyser(i, b, y)
	top_y = y + 1.0

func _geyser(i: int, b: StaticBody3D, y: float) -> void:
	Build.torus(b, 0.5, 0.86, Ashlands.m_dark(), Vector3(0, y + 0.06, 0))
	var plume := Build.pivot(b, Vector3(0, y, 0))
	for k in 3:
		var m := Build.cyl(plume, 0.42 + k * 0.16, 5.6 - k * 1.2, Build.glow(Color(1.0, 0.75 + k * 0.08, 0.5 + k * 0.15, 0.3 - k * 0.07),
			1.4), Vector3(0, 2.8 - k * 0.6, 0), Vector3.ZERO, 0.75 + k * 0.3, 14)
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var light := Build.light(b, Vector3(0, y + 1.6, 0), Color(1.0, 0.6, 0.3), 2.4, 9.0)
	var up: Vector3 = steps[i]["at"]
	# It leans a little the way the stair goes
	var ahead := up.cross(Vector3.UP).normalized() * -1.0
	var s := Bouncer.make(self, global_position + up + Vector3(0, y + 0.1, 0), CAP * 0.95, 15.2, ahead * 0.0)
	_springs[i] = [s, plume, light]

func _build_crown() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	# What there is to stand on at the top: seven columns together
	var way: float = atan2(steps[-1]["at"].x, steps[-1]["at"].z)
	_column(Vector3.ZERO, top_y, 1.32, 0.0)
	for k in 6:
		var a := way + k * TAU / 6.0
		_column(Vector3(sin(a), 0, cos(a)) * 2.22, top_y - (0.12 if k % 2 else 0.0), 1.3, a)
	# And the pipes standing round it, open to the side he comes from
	for k in 15:
		var a := way + deg_to_rad(68.0) + k * deg_to_rad(224.0) / 14.0
		var r := 4.5 + (0.75 if k % 2 else 0.0)
		var tall := sin(float(k) / 14.0 * PI)
		var high := top_y + 3.0 + tall * 11.0 + rng.randf_range(-0.5, 0.5)
		var wide := lerpf(0.62, 0.86, tall)
		var at := Vector3(sin(a) * r, 0, cos(a) * r)
		var b := _column(at, high, wide, a, k % 2 == 0 or high > 0.0)
		Build.torus(b, wide * 0.62, wide * 1.02, Ashlands.m_dark(), Vector3(0, high + 0.02, 0))
		# The slot every organ pipe has, low down in its face
		var mouth := Build.box(b, Vector3(wide * 0.9, 0.34, 0.12), Build.glow(Color(1.0, 0.5, 0.2), 0.35).duplicate(), Vector3(0, top_y + 1.5, -wide * 0.86))
		mouth.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_pipes.append(mouth)
		var flame := Build.pivot(b, Vector3(0, high, 0))
		for g in [[0.62, 1.7, Color(1.0, 0.5, 0.16, 0.6), 2.4], [0.36, 1.0, Color(1.0, 0.88, 0.55), 3.2]]:
			var hot := Build.glow(g[2], g[3])
			Build.sphere(flame, wide * g[0], hot, Vector3(0, wide * 0.5, 0), Vector3(1, 1.15, 1),
				14).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			Build.cyl(flame, wide * g[0] * 0.93, g[1], hot, Vector3(0, wide * 0.72 + float(g[1]) * 0.5, 0), Vector3(3, 0, -4), 0.02,
				14).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		flame.visible = false
		_flames.append(flame)
	var bowl := Structures.stand(self, "ruins/brazier", Vector3(0, top_y - 0.05, 0), Vector3(1.1, 1.5, 1.1), 0.42,
		{"glyph_stone": Color(0.34, 0.3, 0.32)}, rad_to_deg(way))
	_lamp = Build.light(bowl, Vector3(0, 2.6, 0), Color(1.0, 0.6, 0.28), 0.0, 26.0)
	Interactable.create(self, Vector3(0, top_y + 1.0, 0), "Light the organ", _light, 3.2,
		func(): return not Game.flags.has("organ_lit") and _player != null and _player.global_position.y > global_position.y + top_y - 1.5)
	# A stone at the foot of it, for anybody who wonders
	var foot: Vector3 = (steps[0]["at"] as Vector3) * 1.3
	Structures.stand(self, "ruins/road_post", Vector3(foot.x, -0.15, foot.z), Vector3(0.9, 1.9, 0.9), 0.62, {"glyph_stone": Color(0.4, 0.35, 0.37)}, 40.0)
	Interactable.create(self, foot + Vector3.UP, "Read the stone", func():
		w._talk([["Old stone", "THE MOUNTAIN HAD A VOICE BEFORE ANYBODY HAD EARS. WE ONLY CUT THE STOPS."],
			["Old stone", "TREAD, AND IT ANSWERS. BRING IT FIRE, AND IT SINGS."],
			["Pip", "Somebody built an ORGAN out of a VOLCANO, Jax. I have so much respect for these people."]]), 2.4)

func _build_skirt() -> void:
	# The ones that never got tall enough to be any use
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var done: Array[Vector3] = []
	for k in 90:
		var a := rng.randf() * TAU
		var r := rng.randf_range(7.4, 13.2)
		var at := Vector3(sin(a) * r, 0, cos(a) * r)
		if steps.any(func(s): return at.distance_to(s["at"]) < 2.35) or done.any(func(q): return at.distance_to(q) < 1.7) or at.distance_to((steps[0]["at"] as Vector3) * 1.3) < 3.4:
			continue
		done.append(at)
		_column(at, rng.randf_range(0.15, 1.5) * clampf((14.0 - r) / 4.0, 0.25, 1.0), rng.randf_range(0.7, 1.1), rng.randf() * TAU)

# ------------------------------------------------------------------ playing it
func _note(i: int, loud := 0.0) -> void:
	var s: Dictionary = steps[i % STEPS]
	var cap := global_position + (s["at"] as Vector3) + Vector3.UP * (float(s["top"]) - float(s["sunk"]))
	Sfx.play_at("crystal", cap, -1.0 + loud, pitch(i % STEPS))
	_flare(s["glow"], 3.6, _rest(), 0.9)
	FX.ring(cap + Vector3.UP * 0.1, _hue(i % STEPS), 2.2, 0.4)
	if not _pipes.is_empty():
		_flare(_pipes[(i * 7) % _pipes.size()].material_override, 3.0, 1.2 if Game.flags.has("organ_lit") else 0.35, 1.1)

func _flare(m: ShaderMaterial, from: float, to: float, time: float) -> void:
	m.set_shader_parameter("energy", from)
	create_tween().tween_property(m, "shader_parameter/energy", to, time).set_ease(Tween.EASE_OUT)

func _rest() -> float:
	return 0.9 if Game.flags.has("organ_lit") else 0.25

func _physics_process(delta: float) -> void:
	if _player == null:
		_player = get_tree().get_first_node_in_group("player") as Player
		return
	var p := _player.global_position - global_position
	if Vector2(p.x, p.z).length() > 70.0:
		return
	_t += delta
	for i in _springs:
		var up: bool = fmod(_t + i * 0.9, 3.1) < 1.9
		_springs[i][0].process_mode = Node.PROCESS_MODE_INHERIT if up else Node.PROCESS_MODE_DISABLED
		var plume: Node3D = _springs[i][1]
		plume.scale = plume.scale.lerp(Vector3.ONE if up else Vector3(0.5, 0.04, 0.5), clampf(delta * (9.0 if up else 6.0), 0.0, 1.0))
		_springs[i][2].light_energy = 2.4 if up else 0.5
	var here := -1
	if _player.is_on_floor():
		for i in STEPS:
			var s: Dictionary = steps[i]
			if Vector2(p.x - s["at"].x, p.z - s["at"].z).length() < CAP and absf(p.y - (float(s["top"]) - float(s["sunk"]))) < 0.4:
				here = i
				break
	if here >= 0 and here != _on:
		_note(here)
	_on = here if _player.is_on_floor() else -1
	for i in SINKERS:
		var s: Dictionary = steps[i]
		var was: float = s["sunk"]
		s["sunk"] = clampf(was + (1.15 if here == i else -1.6) * delta, 0.0, 4.5)
		if s["sunk"] != was:
			(s["body"] as Node3D).position.y = -float(s["sunk"])
	if _tune >= 0:
		_beat -= delta
		if _beat <= 0.0:
			_note(TUNE[_tune], 3.0)
			_flames[(_tune * 4) % _flames.size()].visible = true
			_beat = 0.21 if _tune % 3 != 2 else 0.42
			_tune += 1
			if _tune >= TUNE.size():
				_tune = -1
				_show_lit()
				FX.shake_near(_player.global_position, 0.25)
	if Game.flags.has("organ_lit"):
		for i in _flames.size():
			_flames[i].scale = Vector3(1.0, 0.85 + 0.25 * sin(_t * 7.0 + i * 2.1), 1.0)

func _light() -> void:
	if Game.flags.has("organ_lit"):
		return
	Game.flags["organ_lit"] = true
	Pastime.settle()
	_tune = 0
	_beat = 0.5
	_lamp.light_energy = 5.0
	FX.flash(global_position + Vector3.UP * (top_y + 1.6), Color(1.0, 0.7, 0.3), 4.0, 0.5)
	Game.add_credits(350)
	Game.add_xp(150)
	Game.notify.emit("The Cinder Organ is lit!  +350 credits", Color(1.0, 0.75, 0.35))
	Game.say("Pip", "It's PLAYING! Jax! The whole mountain's playing! I can feel it in my rivets!")

func _show_lit() -> void:
	for f in _flames:
		f.visible = true
	_lamp.light_energy = 5.0
	for s in steps:
		(s["glow"] as ShaderMaterial).set_shader_parameter("energy", 0.9)
	for m in _pipes:
		(m.material_override as ShaderMaterial).set_shader_parameter("energy", 1.2)
