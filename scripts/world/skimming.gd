class_name Skimming
extends Pastime
## Skimming stones down the river at Haven Falls. Hold to wind up, let go to throw, and press again each time the stone touches
## the water to give it another hop. The hops come quicker and quicker. Bram has done eleven, and will tell anybody.

const X := 11.0
const BEAT := 11
const FIRST := 0.86              # seconds to the first touch, thrown as hard as he can

var state := ""                  # "wind", "fly", "done"
var skips := 0
var wind := 0.0
var _pier := Vector3.ZERO        # where he stands
var _stone: Node3D
var _cam: Camera3D
var _from := Vector3.ZERO
var _to := Vector3.ZERO
var _hop := 0.0                  # how long this hop takes
var _t := 0.0
var _pressed_at := -9.0
var _speed := 0.0
var _was := false
var _clean := 0
var _gauge: ColorRect
var _fill: ColorRect

static func add_to(scene: Node3D) -> void:
	var s := Skimming.new()
	s.name = "Skimming"
	s.w = scene
	scene.add_child(s)

func _ready() -> void:
	var mid := Homeland.river_z(X)
	var bank := mid + 5.0
	while Homeland.height_at(X, bank) < 0.75 and bank < mid + 16.0:
		bank += 0.4
	_pier = Vector3(X, 0.85, mid + 0.8)
	var wood := Build.mat(Color(0.6, 0.46, 0.34), 0.85, 0.0, 0.0, "planks")
	var dark := Structures.m_wood_dark()
	var body := StaticBody3D.new()
	add_child(body)
	var long := bank + 1.6 - (mid - 0.4)
	var c := mid - 0.4 + long * 0.5
	Build.collider_box(body, Vector3(2.2, 0.24, long), Vector3(X, 0.72, c))
	Build.collider_box(body, Vector3(4.4, 0.24, 3.0), Vector3(X, 0.72, mid + 0.6))
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	var n := int(long / 0.44)
	for k in n:
		var wide := 4.4 if k * 0.44 < 2.6 else 2.2
		Build.box(self, Vector3(wide + rng.randf_range(-0.08, 0.08), 0.1, 0.4), wood, Vector3(X + rng.randf_range(-0.04, 0.04), 0.79, mid - 0.7 + (k + 0.5) * 0.44), Vector3(0, rng.randf_range(-1.4, 1.4), 0))
	for k in int(long / 2.6) + 1:
		for x in [-1.0, 1.0]:
			Build.cyl(self, 0.11, 3.4, dark, Vector3(X + x * (2.1 if k == 0 else 1.0), -0.5, mid - 0.3 + k * 2.6), Vector3.ZERO, 0.09, 10)
	StarFloor.keep_clear(self, Vector2(X, bank + 1.0), 4.0)
	Models.place(self, "props/lamp_pole", Vector3(X + 2.0, 0.82, mid + 1.8), 0.0, 0.8)
	Build.light(self, Vector3(X + 1.6, 3.4, mid + 1.8), Color(1.0, 0.82, 0.55), 1.5, 8.0)
	# A heap of good flat ones, sorted by somebody who takes this seriously
	for k in 14:
		var a := k * 2.4
		Build.sphere(self, 0.13, Build.mat(Color(0.5, 0.52, 0.55).lerp(Color(0.66, 0.58, 0.5), rng.randf()), 0.7, 0.0, 0.0, "stone"), Vector3(X - 1.5 + sin(a) * 0.05 * k * 0.6, 0.88 + 0.05 * (k / 5), mid + 1.5 + cos(a) * 0.05 * k * 0.6), Vector3(1.25, 0.34, 1.0), 10)
	# Buoys down the river, so that a good one has something to pass
	for k in 5:
		var x := X + 10.0 + k * 10.0
		var z := Homeland.river_z(x) + (5.0 if k % 2 else -5.0)
		var b := Models.place(self, "dress/buoy", Vector3(x, -0.35, z), k * 40.0, 0.75)
		Swaying.on(b, 0.09, 1.1)
	var talk_at := Vector3(X - 1.45, 0.85, mid + 2.6)
	NPC.create(self, "bram", "Bram", "Nine, and three quarters", talk_at, 130.0, {"skin": Color(0.72, 0.52, 0.4), "hair": Color(0.66, 0.4, 0.2), "hair_style": "short", "hat": "cap", "outfit": "vest", "top": Color(0.86, 0.5, 0.2), "top2": Color(0.95, 0.9, 0.78), "accent": Color(0.3, 0.5, 0.42), "pants": Color(0.36, 0.34, 0.4), "scale": 0.72}, _talk)
	Interactable.create(self, _pier + Vector3(0.6, 0.9, -0.2), "Skim a stone", start, 1.8, func(): return not busy and Game.job_title == "")

func _talk() -> void:
	var b := int(best("skim"))
	if b == 0:
		w._talk([["Bram", "I hold the RECORD, you know. Eleven. Off this very pier."], ["Bram", "Wind up, let go, and then you've got to press right WHEN it touches. It's all in the timing. And the wrist. And the stone."]])
	elif b <= BEAT:
		w._talk([["Bram", "%d? That's quite good. For a grown-up. I've done ELEVEN." % b]])
	else:
		w._talk([["Bram", ["%d. Fine. FINE. I'm only nine, though. Wait till I'm ten." % b, "I've been practising. In secret. I'm up to twelve. In secret.", "Do you think it was the wind? I think it was the wind."][randi() % 3]]])

func start() -> void:
	busy = true
	state = "wind"
	wind = 0.0
	skips = 0
	_clean = 0
	_was = true
	_t = 0.0
	hold_still()
	him().global_position = _pier + Vector3(0.6, 0.05, -0.2)
	him().velocity = Vector3.ZERO
	him()._facing = PI * 0.5
	him().model.rotation.y = PI * 0.5
	him().yaw = -PI * 0.5
	him().pitch = -0.12
	hud("Hold  %s  and let go to throw. Press it again as the stone touches the water.     %s  stop" % [UI.key("interact"), UI.key("dodge")])
	say("Hold to wind up")
	if _gauge == null:
		_gauge = ColorRect.new()
		_gauge.color = Color(0.03, 0.06, 0.1, 0.7)
		_gauge.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
		_gauge.offset_left = -164.0
		_gauge.offset_right = 164.0
		_gauge.offset_top = -160.0
		_gauge.offset_bottom = -136.0
		_ui.get_child(0).add_child(_gauge)
		var good := ColorRect.new()
		good.color = Color(UI.GREEN, 0.4)
		good.position = Vector2(4 + 320 * 0.8, 4)
		good.size = Vector2(320 * 0.2, 16)
		_gauge.add_child(good)
		_fill = ColorRect.new()
		_fill.color = UI.ORANGE
		_fill.position = Vector2(4, 4)
		_fill.size = Vector2(0, 16)
		_gauge.add_child(_fill)
	_gauge.visible = true
	_fill.size.x = 0.0

func stop() -> void:
	busy = false
	state = ""
	hud_off()
	if _stone:
		_stone.queue_free()
		_stone = null
	him().camera.current = true

func _down() -> bool:
	return Input.is_action_pressed("interact") or Input.is_action_pressed("jump") or Input.is_action_pressed("fire")

func _process(delta: float) -> void:
	if not busy or get_tree().paused:
		return
	if him().dead:
		stop()
		return
	hold_still()
	_fade_words(delta)
	_t += delta
	var down := _down()
	var struck := down and not _was
	var let_go := _was and not down
	_was = down
	if Input.is_action_just_pressed("dodge"):
		stop()
		return
	match state:
		"wind":
			if struck:
				wind = 0.001
				_t = 0.0
			if wind > 0.0 and down:
				wind = maxf(0.001, 1.0 - absf(1.0 - fmod(_t * 1.35, 2.0)))
				_fill.size.x = 320.0 * wind
				_fill.color = UI.GREEN if wind > 0.8 else UI.ORANGE
			elif wind > 0.0 and let_go:
				_throw()
		"fly":
			if struck:
				_pressed_at = _t
			_fly()
		"done":
			if _t > 1.6 and (struck or _t > 4.0):
				stop()

func _throw() -> void:
	state = "fly"
	_gauge.visible = false
	him().model.attack(0)
	Sfx.play_at("jax_jump_spring", _pier, -6.0, 1.5)
	_stone = Build.pivot(self)
	Build.sphere(_stone, 0.17, Build.mat(Color(0.56, 0.58, 0.62), 0.5, 0.0, 0.0, "stone"), Vector3.ZERO, Vector3(1.2, 0.36, 1.0), 14)
	_speed = lerpf(6.0, 13.5, wind)
	_hop = FIRST * lerpf(0.62, 1.0, wind)
	_from = _pier + Vector3(1.2, 0.9, -0.3)
	_aim()
	_t = 0.0
	_pressed_at = -9.0
	say("")
	if _cam == null:
		_cam = Camera3D.new()
		add_child(_cam)
		_cam.fov = 62.0
	_cam.global_position = him().camera.global_position
	_cam.global_basis = him().camera.global_basis
	_cam.current = true
	_stone.global_position = _from

func _aim() -> void:
	var x := _from.x + _speed * _hop
	_to = Vector3(x, 0.04, lerpf(_from.z, Homeland.river_z(x), 0.7))

func _fly() -> void:
	var u := _t / _hop
	var p := _from.lerp(_to, minf(u, 1.0))
	p.y = lerpf(_from.y, _to.y, minf(u, 1.0)) + sin(clampf(u, 0.0, 1.0) * PI) * _hop * _hop * 2.4
	_stone.global_position = p
	_stone.rotation = Vector3(0.12, _t * 26.0, 0.1)
	var want := p + Vector3(-5.4, 2.5, 0.0) + Vector3(0, 0, 2.2)
	_cam.global_position = _cam.global_position.lerp(want, 0.09)
	_cam.look_at(p + Vector3(2.2, 0.1, 0))
	clock("%d" % skips if skips > 0 else "", UI.GOLD if skips > BEAT else UI.CREAM)
	# There is a moment either side of the touch when a press counts
	var slack := 0.2 * pow(0.935, skips)
	var off := _pressed_at - _hop
	if _pressed_at > 0.0 and off < -slack:
		if _t < _hop:
			return                   # far too early: it will sink when it lands, unless he presses again in time
		_sink()
	elif _t >= _hop and _pressed_at > 0.0 and absf(off) <= slack and _hop > 0.23:
		_skip(absf(off) < 0.05)
	elif _t >= _hop + slack:
		_sink()

func _skip(clean: bool) -> void:
	skips += 1
	var at := _to
	FX.ring(at + Vector3.UP * 0.03, Color(0.85, 0.97, 1.0), 1.5 if clean else 1.0, 0.5)
	FX.sparks(at, Color(0.85, 0.96, 1.0), 12 if clean else 6, 3.6)
	Sfx.play_at("crystal" if clean else "ui", at, -3.0, 0.8 + skips * 0.045)
	if clean:
		_clean += 1
		say("Clean!", UI.GOLD, 0.35)
	_from = at
	_speed *= 0.985 if clean else 0.95
	_hop *= 0.955 if clean else 0.93
	_aim()
	_t = 0.0
	_pressed_at = -9.0
	if skips == BEAT + 1:
		Game.say("Pip", "TWELVE! That's Bram's record gone! Keep going!")

func _sink() -> void:
	state = "done"
	_t = 0.0
	FX.ring(_to + Vector3.UP * 0.03, Color(0.8, 0.95, 1.0), 2.2, 0.7)
	FX.sparks(_to, Color(0.85, 0.96, 1.0), 16, 4.0)
	Sfx.play_at("hurt", _to, -12.0, 0.6)
	_stone.visible = false
	var far := _to.x - X
	var record := keep("skim", skips)
	var pay := skips * 3
	if skips > BEAT:
		if prize("skim", 320, 40 + pay):
			pay = 320
			w._talk.call_deferred([["Bram", "TWELVE? More than ELEVEN? ...Is that allowed?"], ["Bram", "Here. It's my lucky stone money. I was saving up for a luckier stone."]])
		else:
			pay += 40
	else:
		Game.add_credits(pay)
	clock("")
	say("%d skip%s, %d metres%s\n+%d credits" % [skips, "" if skips == 1 else "s", int(far), "   Your best yet!" if record and skips > 1 else "", pay], UI.GOLD if skips > BEAT else UI.CREAM)
